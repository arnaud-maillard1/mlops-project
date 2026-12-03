# CI/CD: evaluation runs and results storage

Status: design, not implemented yet. The functional requirements are in `eval/README.md` and `infra/mlops/runner/README.md`; this document describes how they are met.

## Overview

Every change to the configuration goes through a pull request, and the pull request is where it is evaluated, reviewed and decided.

1. A PR changes `params.yaml` (or the dataset, or the evaluation code).
2. CI runs `dvc params diff main` to decide whether a run is needed and which kind (see [What gets run](#what-gets-run)).
3. `dvc repro` reruns only the stages whose inputs changed. The others are restored from the DVC cache.
4. For a comparison, the verdicts of the production version (vN) are fetched from `main` with `dvc get . out/verdicts.jsonl --rev main`, and a paired significance test compares them with the candidate's.
5. The bot commits `dvc.lock` and `results/pr<N>_<version>/` to the PR branch, pushes the DVC outputs to the remote, posts the report as a PR comment and sets a commit status.
6. Decision, made by a human:
   - **merged** (squash merge): `main` receives the configuration, its `dvc.lock` (the new baseline) and the results summary. `promote.yml` tags the commit `prod/<version>` and applies the configuration.
   - **closed**: the results stay available on the PR (`refs/pull/<N>/head`, kept by GitHub after the branch is deleted) and in the DVC remote.

Putting a configuration in production is therefore a manual step: merging the PR. A green check only means the evaluation ran; the reviewer reads the difference and its significance before merging.

```mermaid
flowchart LR
    PR["PR to main"] --> C

    subgraph gh["GitHub-hosted runner"]
        C["classify<br/>what changed?"]
    end

    subgraph meduse["Self-hosted runner on meduse (GPU)"]
        E1["Check the served model"] --> E2["Run the evaluation pipeline<br/>(PR vs main (vN))"]
        E2 --> E3["Commit the results<br/>+ PR comment"]
    end

    C -- "to evaluate" --> E1
    C -- "nothing to evaluate" --> OK["skipped ✅"]
    C -- "invalid PR" --> KO["fails ❌"]
    E3 --> H["Human: merge or close"]
```

## Triggers

| Workflow | Runs on | Trigger | Does |
|---|---|---|---|
| `eval.yml` | self-hosted runner (GPU server) | PR to `main` touching `params.yaml`, `dvc.yaml`, `datasets/**`, `eval/pipeline/**` or `eval/dataset/schema.py`; manual (`workflow_dispatch`) | Steps 2 to 5 of the overview |
| `promote.yml` | self-hosted runner | push to `main` touching `params.yaml` | Tags `prod/<version>`, applies the configuration (no GPU needed) |

The code is split in two packages: `eval/dataset/` builds the frozen datasets (schema of a case, shared with the pipeline; export from Langfuse), and `eval/pipeline/` holds the stages of `dvc.yaml` and the comparison. A change to the export code alone does not trigger an evaluation, since it changes neither a dataset nor the way one is evaluated.

`eval.yml` uses a single concurrency group (`eval-gpu`): only one evaluation uses the GPUs at a time, and a new push to a PR cancels the run in progress for that PR.

The bot pushes with `GITHUB_TOKEN`, which does not start new workflows, so its commits do not loop. Since no workflow runs on the bot commit, the workflow sets the commit status on that new SHA itself, so the required check is present on the PR head.

## What gets run

A PR changes exactly one of `generation`, `judge`, `dataset` or the evaluation code. Mixing them would confound the effects (e.g. a candidate compared under a judge changed in the same PR), so CI refuses it and asks to split the PR.

| What changed | Stages rerun by DVC | Outcome |
|---|---|---|
| `generation.*` | `generate`, `judge`, `score` | Comparison with vN (same dataset, same judge, same model) |
| `judge.*` | `validate_judge`, `judge`, `score` | Judge validation, then vN re-judged: new baseline, no comparison |
| `dataset.*` | `validate_judge`, `generate`, `judge`, `score` | Dataset checks (see [Dataset](#dataset)), judge validation on the new annotations, vN evaluated: new baseline, no comparison |
| Evaluation code (`eval/pipeline/`, shared schema `eval/dataset/schema.py`) | stages whose script changed | New baseline, no comparison |
| `model.*`, `serving_mode` | none | CI fails: changing the served model requires a manual restart of the service (see [Open decisions](#open-decisions)) |
| `version` only, comments | none | Skipped |

If the judge validation fails (Cohen's kappa < 0.6 on a criterion, see `docs/projet-mlops.md` section 6), the run stops and no baseline is produced.

## DVC pipeline

```mermaid
flowchart TB
    VAL[("val.jsonl<br/>dataset: vX")]

    VAL --> GEN(["generate<br/>params: generation"])
    VAL --> VJ(["validate_judge<br/>params: judge"])
    VAL --> JU

    GEN --> ANS["out/answers.jsonl"]
    VJ --> KAP["out/judge_validation.json"]
    ANS --> JU(["judge<br/>params: judge"])
    JU --> VER["out/verdicts.jsonl"]
    VER --> SC(["score"])
    SC --> MET["out/metrics.json"]

    subgraph after["After dvc repro (CI step, outside DVC)"]
        CMP(["compare"])
    end
    VER --> CMP
    MAIN[("verdicts of main (vN)")] --> CMP
    CMP --> DIFF["difference + p-value"]
```

The stages are declared in `dvc.yaml`. Each one lists the scripts, files and sections of `params.yaml` it depends on; DVC hashes them and reruns a stage only if one of them changed. This gives the reuse of vN's results "under identical conditions" required by `eval/README.md`, without custom cache keys:

- a judge change reruns only the judging, the answers are reused;
- renaming `version` reruns nothing, since no stage depends on it.

```yaml
# dvc.yaml (sketch)
stages:
  generate:
    cmd: python -m eval.pipeline.generate
    deps: [eval/pipeline/generate.py, eval/dataset/schema.py, datasets/${dataset.version}/val.jsonl, infra/service/UPSTREAM_COMMIT]
    params: [model, generation]
    outs: [out/answers.jsonl]
  judge:
    cmd: python -m eval.pipeline.judge
    deps: [eval/pipeline/judge.py, out/answers.jsonl]
    params: [judge]
    outs: [out/verdicts.jsonl]
  validate_judge:
    cmd: python -m eval.pipeline.validate_judge
    deps: [eval/pipeline/validate_judge.py, eval/dataset/schema.py, datasets/${dataset.version}/val.jsonl]
    params: [judge]
    metrics: [out/judge_validation.json: {cache: false}]
  score:
    cmd: python -m eval.pipeline.score
    deps: [eval/pipeline/score.py, out/verdicts.jsonl]
    metrics: [out/metrics.json: {cache: false}]
```

The paired comparison between vN and vN+1 involves two revisions, which a DVC pipeline does not express. It is a CI step after `dvc repro` (`eval/pipeline/compare.py`), using vN's verdicts fetched with `dvc get --rev main`.

The dataset path is built from `dataset.version` through DVC's templating, which reads `params.yaml` (see [Dataset](#dataset)).

## Dataset

The annotations live in Langfuse, which keeps changing, so the pipeline never reads Langfuse directly. An export step freezes them into a versioned folder, and `params.yaml` names the version to use.

### Export

1. The team annotates the selected cases in Langfuse.
2. `python -m eval.dataset.export --version v3`:
   - pulls the annotated items: request, document, expected key points, annotated answer, human labels per criterion, Langfuse trace id;
   - computes `document_id`, a hash of the document text, so that all the requests about the same paper share it;
   - assigns each item to train or val with the stable rule below;
   - writes `datasets/v3/train.jsonl`, `datasets/v3/val.jsonl` and `datasets/v3/meta.json`.

   It does not touch `params.yaml`: exporting a version and deciding to use it are separate steps.
3. A PR adds `datasets/v3/`; CI runs the dataset checks (see [CI checks on a dataset PR](#ci-checks-on-a-dataset-pr)).
4. When the team decides to use it, a PR sets the `dataset` block of `params.yaml` by hand, with the `sha256` taken from `meta.json`. CI validates the judge on the new val set and evaluates vN on it: the results become the new baseline (see [What gets run](#what-gets-run)).

`meta.json` records the provenance: Langfuse dataset name, export date, number of items per split, split rule, trace ids excluded and why, and the sha256 of `val.jsonl`.

### Reference in `params.yaml`

```yaml
dataset:
  version: v3        # folder datasets/v3/
  sha256: 9f2c...    # hash of datasets/v3/val.jsonl, copied from datasets/v3/meta.json
```

Both fields are set by hand when the team decides to use a version; `sha256` is copied from `meta.json` (or computed with `sha256sum datasets/v3/val.jsonl`). `version` is part of the "same conditions" of a comparison, and lets `dvc params diff` detect a dataset change. `sha256` duplicates what `dvc.lock` records, but it is kept on purpose: objective O2 asks for it, and CI checks it against the file, which catches an edit of a frozen version independently of DVC. It covers `val.jsonl` only, the one file the pipeline reads; the train set is used by people to tune the judge, and by DSPy.

### Stable train/val split

An item that is in train in v2 and moves to val in v3 would be a leak: the judge was tuned on a case it is then validated on, which inflates its kappa. The same leak happens when two answers about the same paper end up on both sides. The split is therefore decided per document, not by a random draw at each export:

```
split = "val" if int(sha256(document_id), 16) % 100 < 30 else "train"
```

A new version only adds items, and all the items about a document always stay on the same side.

### CI checks on a dataset PR

| Check | Catches |
|---|---|
| Existing `datasets/<version>/` folders are unchanged compared to `main` | Edit of a frozen version |
| `dataset.sha256` matches `datasets/<version>/val.jsonl` | Copy error in `params.yaml` |
| Items present in an earlier version keep their split | Train/val leak |
| No document has items in both train and val | Export bug |
| At least 60 cases | Objective O2 not met |

### Git rather than DVC for the dataset files

The articles are public and the volume is small (about 60 documents), so the dataset stays in Git: its diff is reviewed in the PR like code, and members without access to the server can read it. `dvc add datasets/<version>` becomes worth it if real user requests or a much larger volume are added; only `datasets/<version>.dvc` would then be in Git.

Rejected alternatives:

- **Naming a Langfuse dataset in `params.yaml` and reading it at evaluation time**: not frozen, CI depends on Langfuse being up, no diff to review.
- **A `datasets/current/` link**: the version disappears from `params.yaml`, so `dvc params diff` no longer sees a dataset change.

## Results storage

| What | Where | Why |
|---|---|---|
| Per-case answers and verdicts | `out/`, DVC outputs, pushed to the DVC remote; `dvc.lock` in Git points to them | Kept out of GitHub, restored from the cache when unchanged |
| Metrics (`metrics.json`, `judge_validation.json`) | `out/`, committed in Git (`cache: false`) | Small, shown by `dvc metrics diff` |
| Summary of each run | `results/pr<N>_<version>/`, committed in Git | Readable history in `main`, one folder per PR |
| Judge scores per trace | Langfuse (dataset run named `<version>@pr<N>`) | Browsing the cases and comparing runs side by side in the UI |

Each `results/pr<N>_<version>/` folder contains:

- `metrics.json`: pass rate overall and per criterion, judge validation (kappa, 95 % CI), difference with vN and p-value for a comparison;
- `report.md`: the text posted as the PR comment;
- `manifest.json`: what is needed to trace and replay the run.

```json
{
  "kind": "comparison",
  "pr": 12,
  "candidate": {"commit": "<PR head sha>", "version": "summary-v2"},
  "baseline": {"commit": "<main sha>", "version": "summary-v1", "verdicts_md5": "<from main's dvc.lock>"},
  "served_model": {"name": "<from vLLM /v1/models>", "revision": "<...>"},
  "upstream_commit": "<infra/service/UPSTREAM_COMMIT>",
  "seed": 42,
  "workflow_run": "<GitHub Actions run URL>",
  "langfuse_run": "summary-v2@pr12"
}
```

The PR number is used instead of the branch name: branch names may contain `/`, and the number links to the discussion. A new push to the same PR overwrites its folder; earlier runs remain in the branch history.

## Link between results, commits and PRs

The results of a run are committed next to the configuration they evaluate. With a squash merge, a single commit on `main` holds both the new `params.yaml` and the results that justify it, so the link survives the change of SHA between the PR and `main`.

| From | To | How |
|---|---|---|
| PR head commit | results | commit status (e.g. "eval: +6 pts, p = 0.03") linking to the results folder |
| PR | results | PR comment with `report.md`, updated on each run |
| results | commits, PR, workflow run | `manifest.json` |
| production | commit | tag `prod/<version>` set by `promote.yml` |
| production trace in Langfuse | results | the trace carries `version`, the tag `prod/<version>` leads to the commit and its `results/` folder |
| rejected PR | results | `refs/pull/<N>/head`, kept by GitHub after the branch is deleted; outputs in the DVC remote (no `dvc gc` on it) |

## Rules and pitfalls

- **Stale baseline.** If another PR was merged in the meantime, the comparison was made against a version no longer in production. CI checks that `baseline.verdicts_md5` in the manifest matches `main`'s `dvc.lock`, and reruns otherwise. When both PRs modified `dvc.lock`, the second one conflicts: it is rebased onto `main`, keeping `main`'s `dvc.lock`, and CI reruns.
- **Served model.** `model.*` in `params.yaml` is not applied to the service: it describes the model vLLM must serve. Before running, CI checks that the model served by vLLM (`root` in `/v1/models`, reachable from the server only) matches `model.name`; otherwise the "same conditions" guarantee does not hold. vLLM does not expose the revision, so `model.revision` is not checked. The serving mode needs no separate check, since the two modes serve different models.
- **Reproducibility.** With a temperature above 0, answers vary between runs. A fixed `seed` is passed to vLLM and recorded in the manifest. A DVC cache hit returns the stored answers, which is the expected reuse; measuring the variance requires `dvc repro --force`.
- **Evaluation traffic in Langfuse.** Evaluation requests go through LiteLLM like user requests, so they are traced. They are tagged (`metadata.env = eval`) and excluded from the sampling for annotation, otherwise they could end up in the dataset.
- **Shared GPUs.** An evaluation slows down production requests. Latency measured during an evaluation is not production latency.
- **Manual runs.** A run started by hand (`workflow_dispatch`, or on the server) without a PR is for debugging only and is not stored in `results/`.

## Open decisions

- **Applying the configuration in production.** Nothing applies `params.yaml` to the service yet: the LiteLLM configuration has no system prompt. `promote.yml` has to write it somewhere (Open WebUI model preset, LiteLLM hook, ...).
- **DVC remote.** A directory on the GPU server, reached over SSH. Members without access to the server cannot `dvc pull` the per-case outputs, but still see the metrics and summaries in Git.
- **Model change procedure.** Restart the service with the new model, run the evaluation manually on the PR to produce the new baseline, then merge.
- **Repository settings.** Enable squash merge, require the `eval` check on `main`, give the workflow `contents: write` and `statuses: write`.
