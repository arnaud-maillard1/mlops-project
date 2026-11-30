# Evaluation pipeline

Based on `params.yaml`, the production version and the candidate version answer the validation set, the LLM judge grades their answers, and the pipeline computes the comparison metrics. It can be run manually on the server or automatically by the CI runner (see `infra/mlops/runner/README.md`).

## Functional requirements

- **Evaluation**: the pipeline evaluates the candidate configuration on the validation set with the validated judge.
- **Comparison**: it compares the candidate with the production configuration (vN) under identical conditions: same dataset version, same judge version and same model revision. If results of vN already exist for these exact conditions, they are reused; otherwise, vN is evaluated again first.
- **Dataset export**: a script exports the annotated cases from Langfuse into a frozen folder `datasets/<version>/` (train, val and provenance) and writes the version and the hash of the val set into `params.yaml`. An item keeps the same split (train or val) from one dataset version to the next (see `docs/ci-cd.md`).
- **Dataset update**: if only the dataset version changes, the pipeline validates the judge on the new annotations and evaluates the production configuration on the new dataset. No comparison is made, but the results become the new baseline.
- **Storage**: it stores the results of every evaluation, whether run manually or by the CI and whether the candidate is adopted or not, together with the evaluated configuration and the versions used. The per-case answers and verdicts are DVC outputs pushed to the DVC remote, and a summary (metrics, report, configuration and versions used) is written to `results/pr<N>_<version>/` (see `docs/ci-cd.md`).
- **Reuse**: the stages are declared in `dvc.yaml`, and DVC only reruns those whose inputs (scripts, dataset, sections of `params.yaml`) changed.