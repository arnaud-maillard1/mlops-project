#!/usr/bin/env bash
# Remove the runner installed by install.sh.
# Usage:  sudo RUNNER_TOKEN=<removal token> ./uninstall.sh
# The removal token is shown by Settings > Actions > Runners > meduse > Remove.
# Without a token, the service and the files are removed, but the runner stays listed on GitHub
# (delete it there by hand).
set -euo pipefail

RUNNER_USER=gh-runner
RUNNER_HOME=/var/lib/gh-runner
RUNNER_DIR=/opt/actions-runner

if [[ $EUID -ne 0 ]]; then
    echo "Run with sudo: sudo RUNNER_TOKEN=... $0" >&2
    exit 1
fi

if [[ -d $RUNNER_DIR ]]; then
    cd "$RUNNER_DIR"
    if ls /etc/systemd/system/actions.runner.*.service &>/dev/null; then
        ./svc.sh stop || true
        ./svc.sh uninstall
    fi
    if [[ -f .runner && -n ${RUNNER_TOKEN:-} ]]; then
        sudo -u "$RUNNER_USER" ./config.sh remove --token "$RUNNER_TOKEN"
    fi
    cd /
    rm -rf "$RUNNER_DIR"
fi

if command -v semanage &>/dev/null; then
    semanage fcontext --delete "$RUNNER_DIR/runsvc\\.sh" 2>/dev/null || true
fi

if id "$RUNNER_USER" &>/dev/null; then
    userdel "$RUNNER_USER"
    rm -rf "$RUNNER_HOME"
fi

echo "Runner removed."
