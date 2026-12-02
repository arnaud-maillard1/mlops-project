"""Read params.yaml, the configuration evaluated by the pipeline."""

from pathlib import Path

import yaml

PARAMS = Path(__file__).parents[2] / "params.yaml"  # at the root of the repository


def load_params() -> dict:
    with PARAMS.open(encoding="utf-8") as f:
        return yaml.safe_load(f)
