"""Contract of a dataset, shared by the export and the evaluation pipeline.

- `Case`: one line of `datasets/<version>/train.jsonl` or `val.jsonl`.
- `DatasetMeta`: `datasets/<version>/meta.json`, the provenance of a version.
"""

import hashlib
from datetime import datetime
from pathlib import Path

from pydantic import BaseModel, computed_field

# The user message, as a user writes it in the chat: the request, a blank line, then the
# pasted document. send_requests.py and the pipeline write it, LangfuseSource splits it.
MESSAGE_SEPARATOR = "\n\n"


class Case(BaseModel):
    trace_id: str
    request: str  # message of the user, without the document
    document: str  # full text of the document, as the model received it
    answer: str  # answer of the model that the labels judge
    labels: dict[str, bool]  # human label per criterion, e.g. {"fidelity": true}
    key_points: list[str] = []  # expected key points, written by the annotator; the judge checks coverage against them

    @computed_field
    @property
    def document_id(self) -> str:
        """Hash of the document text: all the cases about one paper share it."""
        return hashlib.sha256(" ".join(self.document.split()).encode()).hexdigest()[:16]


class Excluded(BaseModel):
    trace_id: str
    reason: str


class DatasetMeta(BaseModel):
    version: str
    source: str
    exported_at: datetime
    split_rule: str
    cases: dict[str, int]  # number of cases per split
    excluded: list[Excluded]
    val_sha256: str  # sha256 of val.jsonl, to copy into params.yaml


def load_cases(path: Path) -> list[Case]:
    """Read a `train.jsonl` or `val.jsonl` file (used by the pipeline)."""
    with path.open(encoding="utf-8") as f:
        return [Case.model_validate_json(line) for line in f if line.strip()]
