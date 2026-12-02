#!/usr/bin/env bash
# Install the self-hosted GitHub Actions runner on meduse as a systemd service.
# Usage (see README.md):  sudo RUNNER_TOKEN=<registration token> ./install.sh
# Can be run again: steps already done are skipped.
set -euo pipefail

RUNNER_VERSION=2.338.2
RUNNER_SHA256=baebf204307bac6193480852732f0aba2ae97b6c5597c244f4d5558390147c40 # linux-x64, from the release notes
REPO_URL=${REPO_URL:-https://github.com/arnaud-maillard1/mlops-project}
RUNNER_USER=gh-runner
RUNNER_HOME=/var/lib/gh-runner # HOME of the user: caches of uv and of the actions
RUNNER_DIR=/opt/actions-runner # not in a home folder: SELinux would prevent systemd from running it
RUNNER_NAME=meduse
RUNNER_LABELS=meduse,gpu

if [[ $EUID -ne 0 ]]; then
    echo "Run with sudo: sudo RUNNER_TOKEN=... $0" >&2
    exit 1
fi

# 1. Dedicated user, without a shell, sudo or the docker group: the evaluation only calls LiteLLM over HTTP.
if ! id "$RUNNER_USER" &>/dev/null; then
    useradd --system --create-home --home-dir "$RUNNER_HOME" --shell /sbin/nologin "$RUNNER_USER"
fi

# 2. Runner files, owned by the user so that the runner can update itself.
if [[ ! -x $RUNNER_DIR/config.sh ]]; then
    archive=actions-runner-linux-x64-$RUNNER_VERSION.tar.gz
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    curl -fsSL -o "$tmp/$archive" "https://github.com/actions/runner/releases/download/v$RUNNER_VERSION/$archive"
    echo "$RUNNER_SHA256  $tmp/$archive" | sha256sum --check --quiet
    install -d "$RUNNER_DIR"
    tar -xzf "$tmp/$archive" -C "$RUNNER_DIR" # as root: $tmp is only readable by root
    chown -R "$RUNNER_USER:$RUNNER_USER" "$RUNNER_DIR"
fi

# 3. Registration with the repository (as the user: config.sh refuses root).
if [[ ! -f $RUNNER_DIR/.runner ]]; then
    if [[ -z ${RUNNER_TOKEN:-} ]]; then
        read -rsp "Registration token (Settings > Actions > Runners > New self-hosted runner): " RUNNER_TOKEN
        echo
    fi
    cd "$RUNNER_DIR"
    sudo -u "$RUNNER_USER" ./config.sh --unattended --replace \
        --url "$REPO_URL" --token "$RUNNER_TOKEN" \
        --name "$RUNNER_NAME" --labels "$RUNNER_LABELS" --work _work
fi

# 4. systemd service. svc.sh creates runsvc.sh, which systemd only runs with the bin_t label.
cd "$RUNNER_DIR"
if ! ls /etc/systemd/system/actions.runner.*.service &>/dev/null; then
    ./svc.sh install "$RUNNER_USER"
fi
if command -v semanage &>/dev/null; then
    semanage fcontext --list | grep -qF "$RUNNER_DIR/runsvc\\.sh" ||
        semanage fcontext --add --type bin_t "$RUNNER_DIR/runsvc\\.sh"
    restorecon -v "$RUNNER_DIR/runsvc.sh"
fi
./svc.sh start # also shows the status

echo "Runner '$RUNNER_NAME' installed. Check it with the 'Runner check' workflow (see README.md)."
