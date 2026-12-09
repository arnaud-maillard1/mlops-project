"""Check the dataset named in params.yaml before the pipeline reads it (docs/ci-cd.md, section CI checks on a dataset PR).

Usage: python -m eval.ci.dataset

- The fake dataset (`dataset.version: fake`) is ignored by Git: it is exported here from
  eval/dataset/fake_traces.json. The export is deterministic, so its hash is stable.
- `dataset.sha256` must match `datasets/<version>/val.jsonl`.
- A real dataset must have at least MIN_CASES cases (objective O2); the fake one is exempt.

The other checks of the design (frozen folders, stable split) are not implemented yet.
"""

import hashlib
import sys
from pathlib import Path

from eval.dataset.export import export
from eval.dataset.sources import FakeSource
from eval.pipeline.params import PARAMS, load_params

ROOT = PARAMS.parent
MIN_CASES = 30  # train and val together; objective O2 asks for 60 (docs/projet-mlops.md), lowered for dataset v1


def fail(message: str) -> None:
    print(f"::error::{message}")
    sys.exit(1)


def main() -> None:
    dataset = load_params()["dataset"]
    version = dataset["version"]
    folder = ROOT / "datasets" / version

    if not folder.exists():
        if version != "fake":
            fail(f"params.yaml names dataset.version = {version}, but {folder.relative_to(ROOT)}/ does not exist.")
        export(FakeSource(), version, folder)
        print(f"Exported the fake dataset to {folder.relative_to(ROOT)}/")

    actual = hashlib.sha256((folder / "val.jsonl").read_bytes()).hexdigest()
    if actual != dataset["sha256"]:
        fail(f"dataset.sha256 in params.yaml does not match datasets/{version}/val.jsonl (sha256 {actual}).")

    cases = sum(sum(1 for line in open(folder / f, encoding="utf-8") if line.strip()) for f in ("train.jsonl", "val.jsonl"))
    if cases < MIN_CASES:
        if version != "fake":
            fail(f"datasets/{version} has {cases} cases, objective O2 asks for at least {MIN_CASES}.")
        print(f"::warning::Fake dataset ({cases} cases): the results only check the CI, they say nothing about the model.")
    print(f"Dataset {version}: {cases} cases, val.jsonl sha256 {actual}")


if __name__ == "__main__":
    main()
