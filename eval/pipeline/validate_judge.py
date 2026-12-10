"""Validate the judge against the human labels of the validation set (objective O3).

Judges the annotated answers of val.jsonl and compares the verdicts with the labels,
criterion by criterion: Cohen's kappa, its 95 % confidence interval and the confusion matrix.
Writes out/validation_verdicts.jsonl and out/judge_validation.json, then exits with an error
if the kappa of a measurable criterion is below KAPPA_MIN or undefined. A criterion is not
measurable when the humans gave one of its values to fewer than MIN_PER_VALUE cases of val.jsonl.
"""

import json
import math
import sys
from collections import Counter
from pathlib import Path

from eval.dataset.schema import load_cases
from eval.pipeline.judge import judge_summary
from eval.pipeline.params import load_params

KAPPA_MIN = 0.6  # objective O3 (docs/projet-mlops.md)
MIN_PER_VALUE = 3  # below, the kappa rests on one or two cases and means nothing
VERDICTS = Path("out/validation_verdicts.jsonl")
OUT = Path("out/judge_validation.json")


def agreement(judge: list, human: list) -> dict:
    """Cohen's kappa between the judge and the humans; a null verdict is a category of its own."""
    n = len(human)
    p_o = sum(j == h for j, h in zip(judge, human)) / n
    judge_counts, human_counts = Counter(judge), Counter(human)
    p_e = sum(judge_counts[c] * human_counts[c] for c in human_counts) / n**2
    if p_e == 1:  # judge and humans always give the same single value: kappa = 0/0
        kappa, ci95 = None, None
    else:
        kappa = (p_o - p_e) / (1 - p_e)
        margin = 1.96 * math.sqrt(p_o * (1 - p_o) / n) / (1 - p_e)
        ci95 = [max(kappa - margin, -1.0), min(kappa + margin, 1.0)]
    confusion = [{"judge": j, "human": h, "n": count} for (j, h), count in Counter(zip(judge, human)).items()]
    return {"kappa": kappa, "ci95": ci95, "agreement": p_o, "confusion": confusion}


def main() -> None:
    params = load_params()
    cases = load_cases(Path("datasets") / params["dataset"]["version"] / "val.jsonl")

    verdicts = []
    VERDICTS.parent.mkdir(exist_ok=True)
    with VERDICTS.open("w", encoding="utf-8") as f:
        for i, case in enumerate(cases, 1):
            verdict, raw = judge_summary(case, case.answer, params["judge"])
            verdicts.append(verdict)
            line = {"trace_id": case.trace_id, "verdict": verdict, "labels": case.labels, "raw": raw}
            f.write(json.dumps(line, ensure_ascii=False) + "\n")
            print(f"{i}/{len(cases)} {case.trace_id} judge {verdict} human {case.labels}")

    criteria = {}
    for criterion in cases[0].labels:
        human = [case.labels[criterion] for case in cases]
        criteria[criterion] = agreement([v[criterion] for v in verdicts], human)
        # too few cases of one value: the kappa cannot measure agreement, the criterion is only reported
        criteria[criterion]["measurable"] = min(human.count(True), human.count(False)) >= MIN_PER_VALUE
    failed = [c for c, a in criteria.items() if a["measurable"] and (a["kappa"] is None or a["kappa"] < KAPPA_MIN)]
    result = {
        "judge_version": params["judge"]["version"],
        "dataset_version": params["dataset"]["version"],
        "n": len(cases),
        "kappa_min": KAPPA_MIN,
        "passed": not failed,
        "criteria": criteria,
    }
    OUT.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    if failed:
        sys.exit(f"judge validation failed (kappa below {KAPPA_MIN} or undefined): {', '.join(failed)}")


if __name__ == "__main__":
    main()
