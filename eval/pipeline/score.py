"""Score the verdicts of the judge: pass rate, overall and per criterion.

Reads out/verdicts.jsonl and writes out/metrics.json. A verdict other than true or false
is invalid and counts as a failure. A case passes when all its criteria are true.
"""

import json
from pathlib import Path

VERDICTS = Path("out/verdicts.jsonl")
OUT = Path("out/metrics.json")


def main() -> None:
    with VERDICTS.open(encoding="utf-8") as f:
        verdicts = [json.loads(line)["verdict"] for line in f]
    n = len(verdicts)

    criteria = {
        criterion: {
            "pass_rate": sum(v[criterion] is True for v in verdicts) / n,
            "invalid": sum(not isinstance(v[criterion], bool) for v in verdicts),
        }
        for criterion in verdicts[0]
    }
    metrics = {
        "n": n,
        "pass_rate": sum(all(value is True for value in v.values()) for v in verdicts) / n,
        "invalid": sum(any(not isinstance(value, bool) for value in v.values()) for v in verdicts),
        "criteria": criteria,
    }
    OUT.write_text(json.dumps(metrics, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(metrics, indent=2))


if __name__ == "__main__":
    main()
