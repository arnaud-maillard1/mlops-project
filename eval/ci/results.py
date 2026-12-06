"""Write the summary of an evaluation run: metrics.json, report.md and manifest.json (docs/ci-cd.md, section Results storage).

Usage: python -m eval.ci.results --out <folder> --kind <kind> --base <sha> --served-model <name> --run-url <url> [--pr <N>]

Reads what `dvc repro` wrote in out/ (metrics.json, judge_validation.json). For a generation change, compares
the verdicts with those committed at --base (eval/pipeline/compare.py).
"""

import argparse
import json
import re
import subprocess
from pathlib import Path

import yaml

from eval.pipeline.compare import VERDICTS, compare, read_verdicts, verdicts_at
from eval.pipeline.params import PARAMS, load_params

ROOT = PARAMS.parent
PIPELINE_METRICS = ROOT / "out" / "metrics.json"
JUDGE_VALIDATION = ROOT / "out" / "judge_validation.json"
UPSTREAM_COMMIT = ROOT / "infra" / "service" / "UPSTREAM_COMMIT"

OUTCOMES = {
    "generation": "comparison with the production version",
    "judge": "judge validation, then new baseline (no comparison)",
    "dataset": "dataset checks and judge validation, then new baseline (no comparison)",
    "code": "new baseline (no comparison)",
}


def git(*args: str) -> str:
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True, cwd=ROOT).stdout.strip()


def at(rev: str, path: str) -> str | None:
    """Content of a file at a revision, None if absent."""
    result = subprocess.run(["git", "show", f"{rev}:{path}"], capture_output=True, text=True, cwd=ROOT)
    return result.stdout if result.returncode == 0 else None


def verdicts_md5(rev: str) -> str | None:
    """md5 of the verdicts recorded in dvc.lock at a revision: identifies the baseline compared with."""
    lock = yaml.safe_load(at(rev, "dvc.lock") or "") or {}
    outs = lock.get("stages", {}).get("judge", {}).get("outs", [])
    return next((o.get("md5") for o in outs if o.get("path") == VERDICTS), None)


def upstream_commit() -> str | None:
    match = re.search(r"\b[0-9a-f]{40}\b", UPSTREAM_COMMIT.read_text(encoding="utf-8"))
    return match.group(0) if match else None


def pct(x: float) -> str:
    return f"{100 * x:.0f} %"


def pts(x: float) -> str:
    return f"{100 * x:+.0f} pts"


def summary(metrics: dict) -> str:
    """One line for the commit status (at most 140 characters)."""
    line = f"pass rate {pct(metrics['pipeline']['pass_rate'])}"
    if comparison := metrics.get("comparison"):
        line += f", {pts(comparison['difference'])} vs vN (p = {comparison['p_value']:.2f})"
    return line


def report(params: dict, kind: str, metrics: dict, manifest: dict, served_model: str, run_url: str) -> str:
    pipeline, validation, comparison = metrics["pipeline"], metrics["judge_validation"], metrics.get("comparison")
    baseline = manifest["baseline"]
    lines = [f"## Evaluation of `{params['version']}`", "", f"**Change:** `{kind}`, so {OUTCOMES[kind]}.", ""]
    if params["dataset"]["version"] == "fake":
        lines += [
            "> [!WARNING]",
            f"> Fake dataset ({pipeline['n']} validation cases): these results only check the CI plumbing.",
            "",
        ]

    lines += ["### Pass rate", ""]
    if comparison:
        lines += [
            f"| | Production (`{baseline['version']}`) | Candidate (`{params['version']}`) | Difference | p-value |",
            "|---|---|---|---|---|",
        ]
        rows = [("**All criteria**", comparison)] + [(f"`{c}`", r) for c, r in comparison["criteria"].items()]
        for name, r in rows:
            lines.append(
                f"| {name} | {pct(r['baseline_pass_rate'])} | {pct(r['candidate_pass_rate'])} "
                f"| {pts(r['difference'])} (+{r['gained']} / -{r['lost']}) | {r['p_value']:.3f} |"
            )
        lines += [
            "",
            f"{comparison['n']} paired cases, {comparison['test']}: +gained / -lost are the cases that pass only "
            "with the candidate / only with the production version.",
        ]
    else:
        lines += [f"| | `{params['version']}` |", "|---|---|", f"| **All criteria** | {pct(pipeline['pass_rate'])} |"]
        lines += [f"| `{c}` | {pct(r['pass_rate'])} |" for c, r in pipeline["criteria"].items()]
        lines += ["", f"{pipeline['n']} cases. New baseline: later generation changes are compared with it."]
    if pipeline["invalid"]:
        lines += ["", f"{pipeline['invalid']} case(s) with an unreadable verdict, counted as failures."]

    lines += [
        "",
        f"### Judge validation (`{params['judge']['version']}`, kappa ≥ {validation['kappa_min']})",
        "",
        "| Criterion | Cohen's kappa | 95 % CI | Agreement |",
        "|---|---|---|---|",
    ]
    for c, a in validation["criteria"].items():
        kappa = "undefined" if a["kappa"] is None else f"{a['kappa']:.2f}"
        ci = "" if a["ci95"] is None else f"[{a['ci95'][0]:.2f}, {a['ci95'][1]:.2f}]"
        lines.append(f"| `{c}` | {kappa} | {ci} | {pct(a['agreement'])} |")

    seed = "not set" if manifest["seed"] is None else f"`{manifest['seed']}`"
    lines += [
        "",
        "### Run",
        "",
        "| | |",
        "|---|---|",
        f"| Candidate | `{params['version']}` at `{manifest['candidate']['commit'][:7]}` |",
        f"| Production (vN) | `{baseline['version']}` at `{baseline['commit'][:7]}` |",
        f"| Served model | `{served_model}` |",
        f"| Dataset | `{params['dataset']['version']}` |",
        f"| Seed | {seed} |",
        f"| Workflow run | [link]({run_url}) |",
    ]
    return "\n".join(lines) + "\n"


def write(out: Path, kind: str, base: str, served_model: str, run_url: str, pr: int | None) -> None:
    params = load_params()
    baseline_version = (yaml.safe_load(at(base, "params.yaml") or "") or {}).get("version")

    metrics = {
        "pipeline": json.loads(PIPELINE_METRICS.read_text(encoding="utf-8")),
        "judge_validation": json.loads(JUDGE_VALIDATION.read_text(encoding="utf-8")),
    }
    if kind == "generation":
        candidate = read_verdicts((ROOT / VERDICTS).read_text(encoding="utf-8"))
        metrics["comparison"] = compare(verdicts_at(base), candidate)

    manifest = {
        "kind": "comparison" if kind == "generation" else "baseline",
        "changed": kind,
        "pr": pr,
        "candidate": {"commit": git("rev-parse", "HEAD"), "version": params["version"]},
        "baseline": {"commit": base, "version": baseline_version, "verdicts_md5": verdicts_md5(base)},
        "served_model": {"name": served_model, "revision": None},  # vLLM does not expose the revision
        "dataset": params["dataset"],
        "upstream_commit": upstream_commit(),
        "seed": params["generation"].get("seed"),
        "workflow_run": run_url,
        "langfuse_run": None,  # judge scores are not pushed to Langfuse yet
    }
    metrics["summary"] = summary(metrics)

    out.mkdir(parents=True, exist_ok=True)
    (out / "metrics.json").write_text(json.dumps(metrics, indent=2) + "\n", encoding="utf-8")
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    (out / "report.md").write_text(report(params, kind, metrics, manifest, served_model, run_url), encoding="utf-8")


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
