"""Check that vLLM serves the model named in params.yaml (docs/ci-cd.md, section Rules and pitfalls, Served model).

Usage: python -m eval.ci.check_model

vLLM is reachable from the server only (VLLM_URL, default http://127.0.0.1:8000). Writes `served_model` to
$GITHUB_OUTPUT. model.revision is not checked: vLLM does not expose it.
"""

import json
import os
import sys
from urllib.request import urlopen

from eval.pipeline.params import load_params


def main() -> None:
    url = os.environ.get("VLLM_URL", "http://127.0.0.1:8000") + "/v1/models"
    with urlopen(url, timeout=10) as response:
        served = {model["root"] for model in json.load(response)["data"]}
    expected = load_params()["model"]["name"]

    if expected not in served:
        print(f"::error::vLLM serves {', '.join(sorted(served))}, but params.yaml expects model.name = {expected}.")
        sys.exit(1)
    print(f"Served model: {expected}")
    if output := os.environ.get("GITHUB_OUTPUT"):
        with open(output, "a", encoding="utf-8") as f:
            f.write(f"served_model={expected}\n")


if __name__ == "__main__":
    main()
