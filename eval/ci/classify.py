"""Decide what a PR changes, and therefore what the evaluation runs (docs/ci-cd.md, section What gets run).

Usage: python -m eval.ci.classify --base <sha or ref of main>

Writes `kind` and `run` to $GITHUB_OUTPUT (printed otherwise). Exits with 1 when the PR must be refused.

    kind            run    meaning
    generation      true   comparison with the production version
    judge           true   judge validation, then new baseline
    dataset         true   dataset checks, judge validation, then new baseline
    code            true   new baseline
    dataset_files   false  new dataset folder only: dataset checks (not implemented yet)
    none            false  nothing to evaluate (version, comments, other files)

Only a generation change is compared with the production version, so only a generation change must
come alone: mixed with anything else, the difference could not be attributed to it. Judge, dataset and
code changes all end in a new baseline without comparison, so they can be mixed; the kind reported is
then the one whose run covers the others (dataset, then judge, then code).
"""

import argparse
import os
import subprocess
import sys

import yaml

SECTIONS = ("model", "generation", "judge", "dataset")  # sections of params.yaml; `version` alone changes nothing
CODE_PATHS = ("eval/pipeline/", "eval/dataset/schema.py", "dvc.yaml")
DATASET_PATHS = ("datasets/",)


def git(*args: str) -> str:
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True).stdout


def params_at(rev: str) -> dict:
    try:
        return yaml.safe_load(git("show", f"{rev}:params.yaml")) or {}
    except subprocess.CalledProcessError:  # params.yaml absent at that revision
        return {}


def classify(base: str) -> tuple[str, bool]:
    fork_point = git("merge-base", base, "HEAD").strip()  # ignores what was merged into main since
    files = git("diff", "--name-only", fork_point, "HEAD").split()
    old, new = params_at(fork_point), params_at("HEAD")

    changed = {s for s in SECTIONS if old.get(s) != new.get(s)}
    if any(f.startswith(CODE_PATHS) for f in files):
        changed.add("code")
    dataset_files = any(f.startswith(DATASET_PATHS) for f in files)

    if "model" in changed:
        fail(
            "model.* changed: changing the served model requires a manual restart of the service "
            "(docs/ci-cd.md, section Open decisions)."
        )
    kinds = changed | {"dataset"} if dataset_files else changed  # a new dataset folder counts as a dataset change
    if "generation" in kinds and len(kinds) > 1:
        fail(
            f"This PR changes {', '.join(sorted(kinds))}: a generation change is compared with the production "
            "version, so it must come alone, otherwise the difference cannot be attributed to it. Split the PR."
        )
    if changed:
        if len(changed) > 1:
            print(f"Changes: {', '.join(sorted(changed))} (new baseline, no comparison)")
        return next(k for k in ("generation", "dataset", "judge", "code") if k in changed), True
    if dataset_files:
        return "dataset_files", False
    return "none", False


def fail(message: str) -> None:
    print(f"::error::{message}")
    sys.exit(1)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--base", required=True, help="sha or ref of main to compare with")
    kind, run = classify(parser.parse_args().base)

    print(f"kind={kind} run={str(run).lower()}")
    if output := os.environ.get("GITHUB_OUTPUT"):
        with open(output, "a", encoding="utf-8") as f:
            f.write(f"kind={kind}\nrun={str(run).lower()}\n")


if __name__ == "__main__":
    main()
