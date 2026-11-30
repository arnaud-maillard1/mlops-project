# Setup of the self-hosted CI runner on the GPU server

This folder contains the prerequisites, the registration with the repository and the installation as a system service through a script (e.g. `install.sh`).

The runner does not contain any evaluation logic: it executes the evaluation pipeline located in `eval/` (see `eval/README.md`).

## Functional requirements

- **Triggers**: the runner executes the evaluation pipeline on demand, and automatically when a new configuration is proposed for `main`.
- **Report**: it publishes the summary produced by the pipeline (metrics of both versions and statistical significance) where the change is reviewed.
- **Results**: it commits `dvc.lock` and the results summary (`results/pr<N>_<version>/`) to the PR branch and pushes the DVC outputs to the remote, so the results reach `main` with the configuration when the PR is merged.
- **Exclusive GPU use**: it runs one evaluation at a time.