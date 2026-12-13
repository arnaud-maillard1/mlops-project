"""Export the annotated cases into a frozen folder `datasets/<version>/`.

    python -m eval.dataset.export --version v3
    python -m eval.dataset.export --version fake --source fake   # fake dataset, ignored by Git

Writes `train.jsonl`, `val.jsonl` and `meta.json`. It never touches `params.yaml`:
using a version is a separate decision (see docs/ci-cd.md, section Dataset).
"""

import argparse
import hashlib
import sys
from datetime import datetime, timezone
from pathlib import Path

from eval.dataset.schema import Case, DatasetMeta, Excluded
from eval.dataset.sources import FakeSource, LangfuseSource, Source

VAL_PERCENT = 30  # share of the documents in the validation set
SPLIT_RULE = f'"val" if int(sha256(document_id), 16) % 100 < {VAL_PERCENT} else "train"'


def split_of(document_id: str) -> str:
    """Stable split: depends only on the document, never on the export."""
    return "val" if int(hashlib.sha256(document_id.encode()).hexdigest(), 16) % 100 < VAL_PERCENT else "train"


def export(source: Source, version: str, out: Path) -> DatasetMeta:
    splits: dict[str, list[Case]] = {"train": [], "val": []}
    excluded: list[Excluded] = []
    for case in source.fetch():
        missing = [c for c in source.criteria if c not in case.labels]
        if missing:
            excluded.append(Excluded(trace_id=case.trace_id, reason="missing label: " + ", ".join(missing)))
        elif not case.key_points:  # the judge checks coverage against them
            excluded.append(Excluded(trace_id=case.trace_id, reason="no key points"))
        else:
            splits[split_of(case.document_id)].append(case)

    out.mkdir(parents=True, exist_ok=False)  # a version is frozen: never overwrite it
    for split, cases in splits.items():
        cases.sort(key=lambda c: (c.document_id, c.trace_id))  # same input, same bytes, same hash
        with (out / f"{split}.jsonl").open("w", encoding="utf-8", newline="\n") as f:
            for case in cases:
                f.write(case.model_dump_json() + "\n")

    meta = DatasetMeta(
        version=version,
        source=source.name,
        exported_at=datetime.now(timezone.utc).replace(microsecond=0),
        split_rule=SPLIT_RULE,
        cases={s: len(cases) for s, cases in splits.items()},
        excluded=excluded,
        val_sha256=hashlib.sha256((out / "val.jsonl").read_bytes()).hexdigest(),
    )
    (out / "meta.json").write_text(meta.model_dump_json(indent=2) + "\n", encoding="utf-8")
    return meta


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--version", required=True, help="name of the dataset version, e.g. v3")
    parser.add_argument("--source", choices=["langfuse", "fake"], default="langfuse")
    parser.add_argument("--out-dir", type=Path, default=Path("datasets"))
    args = parser.parse_args()

    out = args.out_dir / args.version
    if out.exists():
        sys.exit(f"{out} already exists: dataset versions are frozen, choose a new version name")
    source = FakeSource() if args.source == "fake" else LangfuseSource()

    meta = export(source, args.version, out)
    print(f"cases: {meta.cases}")
    for e in meta.excluded:
        print(f"excluded {e.trace_id}: {e.reason}")
    print(f"val.jsonl sha256: {meta.val_sha256}")
    print("To use this version, set dataset.version and dataset.sha256 in params.yaml by hand.")


if __name__ == "__main__":
    main()
