# Evaluation pipeline

Based on `params.yaml`, the production version and the candidate version answer the validation set, the LLM judge grades their answers, and the pipeline computes the comparison metrics. It can be run manually on the server or automatically by the CI runner (see `infra/mlops/runner/README.md`).

The code is split in two packages:

- `dataset/`: schema of a dataset case (shared with the pipeline) and export of the annotated cases from Langfuse;
- `pipeline/`: stages of `dvc.yaml` (generation, judging, judge validation, scoring) and the comparison with the production version.

## Usage

Dependencies are declared in `pyproject.toml` and installed by [uv](https://docs.astral.sh/uv/). Commands run from the repository root.

```bash
uv run python -m eval.dataset.export --version v3
```

The dataset contract is `dataset/schema.py`: a source (`dataset/sources.py`) provides `Case` objects, the export writes them with a `DatasetMeta`, and the pipeline reads the cases with `load_cases`.

To get a fake dataset, `--source fake` exports invented cases (`dataset/fake_traces.json`) into `datasets/fake/`, which Git ignores. To run the pipeline on it locally, set `dataset.version: fake` in `params.yaml`; never commit that change.

```bash
uv run python -m eval.dataset.export --version fake --source fake
```

## Functional requirements

- **Evaluation**: the pipeline evaluates the candidate configuration on the validation set with the validated judge.
- **Judge validation**: when the judge or the dataset changes, the pipeline measures the agreement between the judge and the human labels of the validation set (Cohen's kappa per criterion, with its confidence interval). If the kappa is below 0.6 on a criterion, the run stops and no baseline is produced.
- **Comparison**: it compares the candidate with the production configuration (vN) under identical conditions: same dataset version, same judge version and same model revision. If results of vN already exist for these exact conditions, they are reused; otherwise, vN is evaluated again first.
- **Dataset export**: a script exports the annotated cases from Langfuse into a frozen folder `datasets/<version>/` (train, val and provenance, including the hash of the val set). It does not modify `params.yaml`: the dataset version to use, and its hash, are set there by hand. The split (train or val) is decided per document, from a hash of its text: all the items about the same paper are on the same side, and stay there from one dataset version to the next (see `docs/ci-cd.md`).
- **Dataset update**: if only the dataset version changes, the pipeline validates the judge on the new annotations and evaluates the production configuration on the new dataset. No comparison is made, but the results become the new baseline.
- **Storage**: it stores the results of every evaluation run on a pull request, whether the candidate is adopted or not, together with the evaluated configuration and the versions used. A manual run without a pull request is for debugging only and is not stored. The per-case answers and verdicts are DVC outputs pushed to the DVC remote, and a summary (metrics, report, configuration and versions used) is written to `results/pr<N>_<version>/` (see `docs/ci-cd.md`).
- **Reuse**: the stages are declared in `dvc.yaml`, and DVC only reruns those whose inputs (scripts, dataset, sections of `params.yaml`) changed.