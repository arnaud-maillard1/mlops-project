"""Create a JSONL file for second human annotation (Cohen's kappa calculation).

Usage:
    python scripts/make_2nd_annotation_file.py datasets/v2/train.jsonl -n 15
"""

import argparse
import json
from pathlib import Path


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="Source JSONL file (e.g. datasets/v2/train.jsonl)")
    parser.add_argument("-n", type=int, default=15, help="Number of cases to include")
    parser.add_argument("-o", "--output", type=Path, help="Output file (default: annotations_2.jsonl in same dir)")
    args = parser.parse_args()

    output = args.output or args.input.parent / "annotations_2.jsonl"

    cases = []
    with args.input.open() as f:
        for i, line in enumerate(f):
            if i >= args.n:
                break
            case = json.loads(line)
            case["labels_2"] = case["labels"].copy()
            cases.append(case)

    with output.open("w", encoding="utf-8") as f:
        for c in cases:
            f.write(json.dumps(c, ensure_ascii=False) + "\n")

    print(f"Created {output} with {len(cases)} cases")


if __name__ == "__main__":
    main()
