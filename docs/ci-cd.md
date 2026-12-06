# CI/CD: evaluation runs and results storage

Status: `eval.yml` runs the pipeline and the comparison, on the fake dataset until the first real version (see [Dataset](#dataset)). Not implemented yet: `promote.yml`, the dataset checks other than the hash and the size, the stale baseline check, the judge scores in Langfuse. The functional requirements are in `eval/README.md` and `infra/mlops/runner/README.md`; this document describes how they are met.

## Overview

Every change to the configuration goes through a pull request, and the pull request is where it is evaluated, reviewed and decided.

1. A PR changes `params.yaml` (or the dataset, or the evaluation code).
2. CI runs `dvc params diff main` to decide whether a run is needed and which kind (see [What gets run](#what-gets-run)).
3. `dvc repro` reruns only the stages whose inputs changed. The others keep their outputs, already committed in Git.
4. For a comparison, the verdicts of the production version (vN) are read from the PR's base commit on `main` (`out/verdicts.jsonl` is committed), and a paired significance test compares them with the candidate's.
5. The bot commits `out/`, `dvc.lock` and `results/pr<N>_<version>/` to the PR branch, posts the report as a PR comment and sets a commit status.
6. Decision, made by a human:
   - **merged** (squash merge): `main` receives the configuration, its outputs and `dvc.lock` (the new baseline) and the results summary. `promote.yml` tags the commit `prod/<version>` and applies the configuration.
   - **closed**: the results stay available on the PR (`refs/pull/<N>/head`, kept by GitHub after the branch is deleted).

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
| `eval.yml` | `classify` on a GitHub-hosted runner, `evaluate` on the self-hosted runner (GPU server) | every PR to `main`, so that its checks can be required; `classify` decides from the changed files and sections whether `evaluate` runs. Manual (`workflow_dispatch`) for debugging | Steps 2 to 5 of the overview |
| `promote.yml` | self-hosted runner | push to `main` touching `params.yaml` | Tags `prod/<version>`, applies the configuration (no GPU needed) |

The code is split in two packages: `eval/dataset/` builds the frozen datasets (schema of a case, shared with the pipeline; export from Langfuse), and `eval/pipeline/` holds the stages of `dvc.yaml` and the comparison. A change to the export code alone does not trigger an evaluation, since it changes neither a dataset nor the way one is evaluated.

`eval.yml` has one concurrency group per PR: a new push to a PR cancels the run in progress for that PR. Only one evaluation uses the GPUs at a time because meduse has a single runner, which runs one job at a time. PRs from forks are not run, since the runner must not execute their code.

The bot pushes with `GITHUB_TOKEN`, which does not start new workflows, and marks its commits `[skip ci]`, otherwise GitHub queues a run awaiting approval on them; its commits therefore do not loop. Since no workflow runs on the bot commit, the workflow sets the commit status on that new SHA itself, so the required check is present on the PR head.

## What gets run

Only a `generation` change is compared with vN, so a `generation` change must come alone: mixed with a judge, dataset or code change, the difference could not be attributed to it (e.g. a candidate compared under a judge changed in the same PR). CI refuses such a PR and asks to split it. Judge, dataset and code changes all end in a new baseline without comparison, so they can be combined in one PR; the run is then the one of the widest change (dataset, then judge, then code).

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
    KAP --> JU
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

- a judge change reruns the judge validation and the judging, the answers are reused;
- renaming `version` reruns nothing, since no stage depends on it.

The stages and their exact dependencies are in `dvc.yaml`, at the root of the repository. `judge` also depends on `out/judge_validation.json`: the judge validation runs first, and when it fails, `dvc repro` stops before the judging.

The paired comparison between vN and vN+1 involves two revisions, which a DVC pipeline does not express. It is a CI step after `dvc repro` (`eval/pipeline/compare.py`, called by `eval/ci/results.py`), using vN's verdicts read from Git at the PR's base commit. Both versions answer the same cases, so the test is paired: McNemar's exact test (two-sided) on the cases where they disagree, overall and per criterion. A case passes when all its criteria are true; an unreadable verdict counts as a failure.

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

### Fake dataset, until the first real version

`params.yaml` names `dataset.version: fake` until the team exports a real version. The fake dataset is built from the invented cases of `eval/dataset/fake_traces.json` (5 cases, 3 in val). It is ignored by Git: `eval/ci/dataset.py` exports it in CI before `dvc repro`. The export is deterministic, so `val.jsonl` keeps the same hash and `dataset.sha256` can be checked. Its results only check the CI plumbing; the report says so.

### CI checks on a dataset PR

Implemented in `eval/ci/dataset.py`, run before the pipeline: the hash and the size (the fake dataset is exempt from the size). The other checks are not implemented yet.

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
| Per-case answers and verdicts | `out/`, committed in Git (`cache: false`), their hashes in `dvc.lock` | Small, readable in the PR |
| Metrics (`metrics.json`, `judge_validation.json`) | `out/`, committed in Git (`cache: false`) | Small, shown by `dvc metrics diff` |
| Summary of each run | `results/pr<N>_<version>/`, committed in Git | Readable history in `main`, one folder per PR |
| Judge scores per trace | Langfuse (dataset run named `<version>@pr<N>`) | Browsing the cases and comparing runs side by side in the UI |

There is no DVC remote: DVC only decides which stages to rerun. The outputs are small text files (about 100 kB per run), so they are committed to Git like the datasets. Every checkout has the results of its configuration, the reviewer reads the per-case answers and verdicts in the PR, and nothing depends on the server being up or still existing. If the outputs grew large or became confidential, they would become cached outputs pushed to a remote, without changing the pipeline.

Each `results/pr<N>_<version>/` folder contains:

- `metrics.json`: pass rate overall and per criterion, judge validation (kappa, 95 % CI), difference with vN and p-value for a comparison, and the one-line summary used as commit status;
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

`langfuse_run` stays `null` until the judge scores are pushed to Langfuse. The manifest also records the `dataset` block of `params.yaml`.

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
| rejected PR | results | `refs/pull/<N>/head`, kept by GitHub after the branch is deleted, outputs included |

## Rules and pitfalls

- **Stale baseline.** If another PR was merged in the meantime, the comparison was made against a version no longer in production. The manifest records `baseline.verdicts_md5`, taken from the base commit's `dvc.lock`; CI does not check it against `main` yet, so after another merge the PR must be updated from `main` to rerun. When both PRs modified `dvc.lock` and `out/`, the second one conflicts: it is rebased onto `main`, keeping `main`'s `dvc.lock` and `out/`, and CI reruns.
- **Served model.** `model.*` in `params.yaml` is not applied to the service: it describes the model vLLM must serve. Before running, CI checks that the model served by vLLM (`root` in `/v1/models`, reachable from the server only) matches `model.name`; otherwise the "same conditions" guarantee does not hold. vLLM does not expose the revision, so `model.revision` is not checked. The serving mode needs no separate check, since the two modes serve different models.
- **Reproducibility.** With a temperature above 0, answers vary between runs. `generation.seed` in `params.yaml`, when set, is passed to vLLM and recorded in the manifest. When nothing changed, DVC keeps the committed answers, which is the expected reuse; measuring the variance requires `dvc repro --force`.
- **Evaluation traffic in Langfuse.** Evaluation requests go through LiteLLM like user requests, so they are traced. They carry the Langfuse tag `eval` (set by `chat()` in `eval/pipeline/llm.py`) and are excluded from the sampling for annotation, otherwise they could end up in the dataset.
- **Shared GPUs.** An evaluation slows down production requests. Latency measured during an evaluation is not production latency.
- **Manual runs.** A run started by hand (`workflow_dispatch`, or on the server) without a PR is for debugging only and is not stored in `results/`.

## Open decisions

- **Applying the configuration in production.** Nothing applies `params.yaml` to the service yet: the LiteLLM configuration has no system prompt. `promote.yml` has to write it somewhere (Open WebUI model preset, LiteLLM hook, ...).
- **Model change procedure.** Restart the service with the new model, run the evaluation manually on the PR to produce the new baseline, then merge.
- **Repository settings.** Enable squash merge, require the `eval` check on `main`, give the workflow `contents: write` and `statuses: write`.
