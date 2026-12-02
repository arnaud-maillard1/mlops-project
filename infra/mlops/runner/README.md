# Setup of the self-hosted CI runner on the GPU server

This folder installs the GitHub Actions runner on meduse as a systemd service (`install.sh`) and removes it (`uninstall.sh`).

The runner does not contain any evaluation logic: it executes the evaluation pipeline located in `eval/` (see `eval/README.md`).

## Functional requirements

- **Triggers**: the runner executes the evaluation pipeline on demand, and automatically when a new configuration is proposed for `main`.
- **Report**: it publishes the summary produced by the pipeline (metrics of both versions and statistical significance) where the change is reviewed.
- **Results**: it commits `dvc.lock` and the results summary (`results/pr<N>_<version>/`) to the PR branch and pushes the DVC outputs to the remote, so the results reach `main` with the configuration when the PR is merged.
- **Exclusive GPU use**: it runs one evaluation at a time.

## How it is set up

| What | Value | Why |
|---|---|---|
| User | `gh-runner`, system user without shell, sudo or `docker` group, home `/var/lib/gh-runner` | The evaluation only calls LiteLLM over HTTP; the `docker` group would give root access to the server |
| Files | `/opt/actions-runner` | SELinux (enforcing on meduse) prevents systemd from running a script stored in a home folder; `runsvc.sh` gets the `bin_t` label |
| Name, labels | `meduse`; `self-hosted`, `meduse`, `gpu` | Workflows target it with `runs-on: [self-hosted, meduse]` |
| Service | `actions.runner.<owner>-<repo>.meduse.service` | Starts with the server |
| Instances | one | A runner runs one job at a time, which gives the exclusive GPU use |
| Network | outbound HTTPS to GitHub only, no open port | The runner polls GitHub for jobs |

The workflows reach vLLM directly on `127.0.0.1:8000` (served model check) and LiteLLM through Caddy (`https://meduse.einet.ad.eivd.ch:8443/v1`), like the users. Caddy uses a certificate signed by the meduse CA, which the server itself does not trust: the step calling LiteLLM sets `SSL_CERT_FILE` to `infra/service/client/meduse-root.crt`. This variable replaces the trust store, so it is set on that step only.

## Installation

Requires sudo on meduse. The dependencies of the runner (`libicu`, `lttng-ust`, `krb5-libs`, `openssl-libs`) are already installed on meduse.

1. Create a LiteLLM key for the CI (e.g. `ci-eval`, with a budget) and add it as the repository secret `MEDUSE_API_KEY` (Settings > Secrets and variables > Actions). Personal keys are not used in the CI.
2. Get a registration token: Settings > Actions > Runners > New self-hosted runner, the value after `--token` (valid one hour).
3. On meduse, from a clone of this repository:

   ```bash
   sudo RUNNER_TOKEN=<token> infra/mlops/runner/install.sh
   ```

   Without `RUNNER_TOKEN`, the script asks for it. It can be run again: steps already done are skipped.

4. Check that the runner is listed as *Idle* in Settings > Actions > Runners, then run the **Runner check** workflow (Actions > Runner check > Run workflow). It checks the GPUs, the model served by vLLM, the Python environment and a call to LiteLLM with the CI key.

The runner updates itself when GitHub publishes a new version; `RUNNER_VERSION` in `install.sh` only sets the version installed first.

## Operation

```bash
systemctl status 'actions.runner.*'           # state of the service
journalctl -u 'actions.runner.*' -f           # logs
sudo systemctl restart 'actions.runner.*'
```

The jobs run in `/opt/actions-runner/_work/`.

## Removal

```bash
sudo RUNNER_TOKEN=<removal token> infra/mlops/runner/uninstall.sh
```

The removal token is shown by Settings > Actions > Runners > meduse > Remove. Without it, the service, the files and the user are removed, but the runner stays listed on GitHub until it is deleted there.
