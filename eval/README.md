# Evaluation pipeline

Based on `params.yaml`, the production version and the candidate version answer the validation set, the LLM judge grades their answers, and the pipeline computes the comparison metrics. It can be run manually on the server or automatically by the CI runner (see `infra/mlops/runner/README.md`).

```mermaid
flowchart LR
    DS["Frozen dataset"] -- "documents + requests" --> GEN
    P["params.yaml"] -- "system prompt, temperature" --> GEN
    P -- "judge prompt" --> JU
    P -- "judge prompt" --> VJ
    DS -- "annotated answers + human labels" --> VJ["Validate the judge<br/>(judge model)"]
    VJ -- "kappa per criterion<br/>(below 0.6: stop)" --> R
    GEN["Generate<br/>(evaluated model)"] -- "summaries" --> JU["Judge<br/>(judge model)"]
    DS -- "documents + expected key points" --> JU
    JU -- "per-case verdicts<br/>(fidelity, coverage, ...)" --> SC["Score"]
    SC -- "pass rate" --> CMP["Compare"]
    MAIN["Verdicts of main (vN)"] -- "vN verdicts" --> CMP
    CMP -- "difference + p-value" --> R["Results"]
```

The stages and their dependencies are declared in `dvc.yaml`.

The code is split in two packages:

- `dataset/`: schema of a dataset case (shared with the pipeline) and export of the annotated cases from Langfuse;
- `pipeline/`: stages of `dvc.yaml` (generation, judging, judge validation, scoring) and the comparison with the production version.

## Usage

Commands run from the repository root; `uv run` installs the dependencies declared in `pyproject.toml`.

### Dataset

Send the selected documents (one `.txt` file each) to the model, as a user of Open WebUI would, with the same request for all and the `generation` settings of `params.yaml`. The traces appear in Langfuse, ready to be annotated. Needs `MEDUSE_API_KEY` (see below):

```bash
uv run python -m eval.dataset.send_requests path/to/documents --request "Summarize this document."
```

Export the annotated cases from Langfuse into `datasets/<version>/`:

```bash
uv run python -m eval.dataset.export --version v3
```

Export a fake dataset of invented cases (`dataset/fake_traces.json`) into `datasets/fake/`, ignored by Git:

```bash
uv run python -m eval.dataset.export --version fake --source fake
```

### Evaluation pipeline

The pipeline calls the model `main` through LiteLLM, on meduse by default. It needs `MEDUSE_API_KEY` (your personal LiteLLM key, exported in your shell) and the meduse certificate installed (`install-meduse-cert.sh`, see the [service README](../infra/service/README.md#2-installer-le-certificat-une-fois-par-poste)). Set `LLM_BASE_URL` to use another LiteLLM, e.g. `http://localhost:4000/v1`.

Run the pipeline; DVC only reruns the stages whose inputs (scripts, dataset, sections of `params.yaml`) changed:

```bash
uv run dvc repro
```

Until the first real dataset version, `params.yaml` names the fake dataset (`dataset.version: fake`); export it first with the command above (the CI does it with `python -m eval.ci.dataset`). Its results only check the plumbing.

Compare the verdicts in `out/` with those of the production version, committed on `main` (paired McNemar test, what the CI reports on a generation PR):

```bash
uv run python -m eval.pipeline.compare --base main
```

The stages write their outputs in `out/`, committed to Git with `dvc.lock`:

| File | Written by | Content |
|---|---|---|
| `answers.jsonl` | `generate` | summary generated for each case of the val set |
| `verdicts.jsonl` | `judge` | verdict of the judge on each generated summary |
| `validation_verdicts.jsonl` | `validate_judge` | verdict of the judge on each annotated answer, next to the human labels |
| `judge_validation.json` | `validate_judge` | per criterion: Cohen's kappa, 95 % CI, confusion matrix |
| `metrics.json` | `score` | pass rate, overall and per criterion |

## Functional requirements

- **Evaluation**: the pipeline evaluates the candidate configuration on the validation set with the validated judge.
- **Judge validation**: when the judge or the dataset changes, the pipeline measures the agreement between the judge and the human labels of the validation set (Cohen's kappa per criterion, with its confidence interval). If the kappa is below 0.6 on a criterion, the run stops and no baseline is produced. A criterion with fewer than 3 cases of either human value in val is not measurable: it is reported but does not stop the run.
- **Comparison**: it compares the candidate with the production configuration (vN) under identical conditions: same dataset version, same judge version and same model revision. If results of vN already exist for these exact conditions, they are reused; otherwise, vN is evaluated again first.
- **Dataset export**: a script exports the annotated cases from Langfuse into a frozen folder `datasets/<version>/` (train, val and provenance, including the hash of the val set). It does not modify `params.yaml`: the dataset version to use, and its hash, are set there by hand. The split (train or val) is decided per document, from a hash of its text: all the items about the same paper are on the same side, and stay there from one dataset version to the next (see `docs/ci-cd.md`).
- **Dataset update**: if only the dataset version changes, the pipeline validates the judge on the new annotations and evaluates the production configuration on the new dataset. No comparison is made, but the results become the new baseline.
- **Storage**: it stores the results of every evaluation run on a pull request, whether the candidate is adopted or not, together with the evaluated configuration and the versions used. A manual run without a pull request is for debugging only and is not stored. The per-case answers and verdicts are committed to Git in `out/` (small text files, no DVC remote), and a summary (metrics, report, configuration and versions used) is written to `results/pr<N>_<version>/` (see `docs/ci-cd.md`).
- **Reuse**: the stages are declared in `dvc.yaml`, and DVC only reruns those whose inputs (scripts, dataset, sections of `params.yaml`) changed.