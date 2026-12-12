"""Compute Cohen's kappa between two human annotations (inter-rater agreement).

Usage:
    python scripts/compute_kappa.py datasets/v2/annotations_2.jsonl

Compares labels (annotator 1) with labels_2 (annotator 2) for each criterion.
"""

import argparse
import json
import math
from collections import Counter
from pathlib import Path


def agreement(a: list, b: list) -> dict:
    """Cohen's kappa between two annotators (from eval/pipeline/validate_judge.py).

    Kappa = 1.0 (perfect), 0.0 (chance), < 0.0 (worse than chance).
    """
    n = len(a)
    p_o = sum(x == y for x, y in zip(a, b)) / n  # observed agreement
    a_counts, b_counts = Counter(a), Counter(b)
    p_e = sum(a_counts[c] * b_counts[c] for c in set(a) | set(b)) / n**2  # expected by chance
    if p_e == 1:  # both always give the same value
        kappa, ci95 = None, None
    else:
        kappa = (p_o - p_e) / (1 - p_e)  # Cohen's kappa formula
        margin = 1.96 * math.sqrt(p_o * (1 - p_o) / n) / (1 - p_e)  # 95% CI
        ci95 = [max(kappa - margin, -1.0), min(kappa + margin, 1.0)]
    confusion = Counter(zip(a, b))  # (a, b) pair counts
    return {"kappa": kappa, "ci95": ci95, "agreement": p_o, "confusion": dict(confusion)}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="JSONL file with labels and labels_2")
    args = parser.parse_args()

    cases = [json.loads(line) for line in args.input.read_text().strip().split("\n")]
    criteria = list(cases[0]["labels"].keys())

    print(f"Cases: {len(cases)}")
    print()
    for criterion in criteria:
        a1 = [c["labels"][criterion] for c in cases]
        a2 = [c["labels_2"][criterion] for c in cases]
        result = agreement(a1, a2)

        kappa = "undefined" if result["kappa"] is None else f"{result['kappa']:.2f}"
        ci = "" if result["ci95"] is None else f" (95% CI: [{result['ci95'][0]:.2f}, {result['ci95'][1]:.2f}])"
        print(f"{criterion}: kappa = {kappa}{ci}, agreement = {result['agreement']:.0%}")


if __name__ == "__main__":
    main()
