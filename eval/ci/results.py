"""Write the summary of an evaluation run: metrics.json, report.md and manifest.json (docs/ci-cd.md, section Results storage).

Usage: python -m eval.ci.results --out <folder> --kind <kind> --base <sha> --served-model <name> --run-url <url> [--pr <N>]

Reads the metrics written by the pipeline in out/metrics.json. Until the pipeline is implemented, this file does
not exist and the summary says so.
"""

import argparse
import json
import re
import subprocess
from pathlib import Path

import yaml

from eval.pipeline.params import PARAMS, load_params

ROOT = PARAMS.parent
PIPELINE_METRICS = ROOT / "out" / "metrics.json"
UPSTREAM_COMMIT = ROOT / "infra" / "service" / "UPSTREAM_COMMIT"

OUTCOMES = {
    "generation": "comparison with the production version",
    "judge": "judge validation, then new baseline (no comparison)",
    "dataset": "dataset checks and judge validation, then new baseline (no comparison)",
    "code": "new baseline (no comparison)",
}


def git(*args: str) -> str:
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True, cwd=ROOT).stdout.strip()


def upstream_commit() -> str | None:
    match = re.search(r"\b[0-9a-f]{40}\b", UPSTREAM_COMMIT.read_text(encoding="utf-8"))
    return match.group(0) if match else None


def write(out: Path, kind: str, base: str, served_model: str, run_url: str, pr: int | None) -> None:
    params = load_params()
    baseline_version = (yaml.safe_load(git("show", f"{base}:params.yaml")) or {}).get("version")

    if PIPELINE_METRICS.exists():
        metrics = json.loads(PIPELINE_METRICS.read_text(encoding="utf-8"))
    else:
        metrics = {"status": "not_implemented"}

    manifest = {
        "kind": "comparison" if kind == "generation" else "baseline",
        "changed": kind,
        "pr": pr,
        "candidate": {"commit": git("rev-parse", "HEAD"), "version": params["version"]},
        "baseline": {"commit": base, "version": baseline_version, "verdicts_md5": None},  # from main's dvc.lock, later
        "served_model": {"name": served_model, "revision": None},  # vLLM does not expose the revision
        "upstream_commit": upstream_commit(),
        "seed": None,  # passed to vLLM once generation is implemented
        "workflow_run": run_url,
        "langfuse_run": f"{params['version']}@pr{pr}" if pr else None,
    }

    lines = [
        f"## Evaluation of `{params['version']}`",
        "",
        f"**Change:** `{kind}`, so {OUTCOMES[kind]}.",
        "",
    ]
    if metrics.get("status") == "not_implemented":
        lines += [
            "> [!WARNING]",
            "> The evaluation pipeline is not implemented yet: no answers were generated or judged.",
            "> This report only checks the CI plumbing.",
            "",
        ]
    lines += [
        "| | |",
        "|---|---|",
        f"| Candidate | `{params['version']}` at `{manifest['candidate']['commit'][:7]}` |",
        f"| Production (vN) | `{baseline_version}` at `{base[:7]}` |",
        f"| Served model | `{served_model}` |",
        f"| Dataset | `{params['dataset']['version']}` |",
        f"| Judge | `{params['judge']['version']}` |",
        f"| Workflow run | [link]({run_url}) |",
    ]

    out.mkdir(parents=True, exist_ok=True)
    (out / "metrics.json").write_text(json.dumps(metrics, indent=2) + "\n", encoding="utf-8")
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    (out / "report.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--kind", required=True, choices=OUTCOMES)
    parser.add_argument("--base", required=True, help="sha of main the candidate is compared with")
    parser.add_argument("--served-model", required=True)
    parser.add_argument("--run-url", required=True)
    parser.add_argument("--pr", type=int)
    args = parser.parse_args()
    write(args.out, args.kind, args.base, args.served_model, args.run_url, args.pr)


if __name__ == "__main__":
    main()
