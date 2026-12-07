"""Compare the verdicts of the candidate with those of the production version (vN), case by case.

    python -m eval.pipeline.compare --base main

Not a DVC stage: the comparison involves two revisions (docs/ci-cd.md, section DVC pipeline).
The verdicts of vN are read from Git at the base revision (out/verdicts.jsonl is committed),
those of the candidate from the working tree.

Both versions answer the same cases, so the test is paired: McNemar's exact test on the cases
where they disagree (binomial test, two-sided). A case passes when all its criteria are true.
"""

import argparse
import json
import subprocess
from math import comb
from pathlib import Path

from eval.pipeline.params import PARAMS

ROOT = PARAMS.parent
VERDICTS = "out/verdicts.jsonl"


def read_verdicts(text: str) -> dict[str, dict]:
    return {line["trace_id"]: line["verdict"] for line in map(json.loads, text.splitlines()) if line}


def verdicts_at(rev: str) -> dict[str, dict]:
    """Verdicts committed at a revision; raises if that revision has none (no baseline yet)."""
    result = subprocess.run(["git", "show", f"{rev}:{VERDICTS}"], capture_output=True, text=True, cwd=ROOT)
    if result.returncode != 0:
        raise SystemExit(f"no {VERDICTS} at {rev}: the production version has no baseline to compare with")
    return read_verdicts(result.stdout)


def mcnemar_exact(b: int, c: int) -> float:
    """Two-sided p-value of McNemar's exact test, b and c being the two kinds of discordant pairs."""
    n = b + c
    if n == 0:
        return 1.0
    tail = sum(comb(n, k) for k in range(min(b, c) + 1)) / 2**n
    return min(1.0, 2 * tail)


def paired(baseline: list[bool], candidate: list[bool]) -> dict:
    n = len(baseline)
    lost = sum(b and not c for b, c in zip(baseline, candidate))  # passed in vN, fails in the candidate
    gained = sum(c and not b for b, c in zip(baseline, candidate))
    return {
        "baseline_pass_rate": sum(baseline) / n,
        "candidate_pass_rate": sum(candidate) / n,
        "difference": (gained - lost) / n,
        "gained": gained,
        "lost": lost,
        "p_value": mcnemar_exact(lost, gained),
    }


def compare(baseline: dict[str, dict], candidate: dict[str, dict]) -> dict:
    """Overall and per-criterion comparison; both must cover the same cases and criteria."""
    if baseline.keys() != candidate.keys():
        raise SystemExit(
            "the candidate and the production version were not evaluated on the same cases "
            f"({len(baseline.keys() ^ candidate.keys())} differ): the comparison is not paired"
        )
    ids = sorted(baseline)
    criteria = list(baseline[ids[0]])
    if any(list(candidate[i]) != criteria for i in ids):
        raise SystemExit("the candidate and the production version were not judged on the same criteria")

    def passed(verdicts: dict, i: str, criterion: str | None = None) -> bool:
        values = [verdicts[i][criterion]] if criterion else verdicts[i].values()
        return all(value is True for value in values)  # an invalid verdict counts as a failure, as in score.py

    return {
        "n": len(ids),
        "test": "McNemar exact, two-sided",
        **paired([passed(baseline, i) for i in ids], [passed(candidate, i) for i in ids]),
        "criteria": {
            c: paired([passed(baseline, i, c) for i in ids], [passed(candidate, i, c) for i in ids]) for c in criteria
        },
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--base", default="main", help="revision of the production version (default: main)")
    args = parser.parse_args()
    candidate = read_verdicts((ROOT / VERDICTS).read_text(encoding="utf-8"))
    print(json.dumps(compare(verdicts_at(args.base), candidate), indent=2))


if __name__ == "__main__":
    main()
