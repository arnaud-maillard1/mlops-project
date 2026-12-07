"""Sources of annotated cases for the export."""

import json
import os
from pathlib import Path

import httpx
from pydantic import TypeAdapter

from eval.dataset.schema import MESSAGE_SEPARATOR, Case


class Source:
    name: str  # recorded in meta.json
    criteria: list[str]  # labels every case must have; a case missing one is excluded

    def fetch(self) -> list[Case]:
        raise NotImplementedError(f"{type(self).__name__} must implement fetch()")


class FakeSource(Source):
    """Invented cases read from fake_traces.json, to develop without Langfuse."""

    name = "fake"
    criteria = ["fidelity", "coverage"]

    def fetch(self) -> list[Case]:
        path = Path(__file__).with_name("fake_traces.json")
        return TypeAdapter(list[Case]).validate_json(path.read_bytes())


QUEUE_ID = "cmxd3r1q3000poe0765hm6a70"  # annotation queue "MLOPS"


def parse_key_points(comment: str | None) -> list[str]:
    """Key points written in the comment of the coverage score, one per line starting with "-".

    A line that does not start with "-" continues the previous point (line wrapped by the annotator).
    """
    points: list[str] = []
    for line in (comment or "").splitlines():
        line = line.strip()
        if line.startswith("-"):
            points.append(line.lstrip("- ").strip())
        elif line and points:
            points[-1] += " " + line
    return points


class LangfuseSource(Source):
    """Generations annotated in the Langfuse annotation queue QUEUE_ID (Langfuse v4 API).

    Environment variables: LANGFUSE_PUBLIC_KEY, LANGFUSE_SECRET_KEY; LANGFUSE_HOST optional (meduse by default).
    """

    name = "langfuse"
    criteria = ["fidelity", "coverage", "length"]  # names of the Langfuse score configs, lowercased

    def __init__(self) -> None:
        self.client = httpx.Client(
            base_url=os.environ.get("LANGFUSE_HOST", "https://meduse.einet.ad.eivd.ch:3443"),
            auth=(os.environ["LANGFUSE_PUBLIC_KEY"], os.environ["LANGFUSE_SECRET_KEY"]),
            timeout=60,
        )

    def get(self, path: str, params: dict) -> dict:
        response = self.client.get(path, params=params)
        response.raise_for_status()
        return response.json()

    def scores(self) -> list[dict]:
        """All the scores given in the queue, oldest first."""
        scores, cursor = [], None
        while True:
            params = {"queueId": QUEUE_ID, "fields": "details,subject", "limit": 100}
            if cursor:
                params["cursor"] = cursor
            page = self.get("/api/public/v3/scores", params)
            scores += page["data"]
            cursor = page["meta"].get("cursor")
            if not cursor:
                return sorted(scores, key=lambda s: s["timestamp"])

    def observation(self, observation_id: str) -> dict:
        condition = {"type": "string", "column": "id", "operator": "=", "value": observation_id}
        params = {"filter": json.dumps([condition]), "fields": "core,io"}
        return self.get("/api/public/v2/observations", params)["data"][0]

    def fetch(self) -> list[Case]:
        by_observation: dict[str, list[dict]] = {}
        for score in self.scores():
            by_observation.setdefault(score["subject"]["id"], []).append(score)

        cases = []
        for observation_id, scores in by_observation.items():
            # oldest score per criterion: with two annotators, the first one is kept
            first: dict[str, dict] = {}
            for score in scores:
                first.setdefault(score["name"].lower(), score)

            observation = self.observation(observation_id)
            message = json.loads(observation["input"])[-1]["content"]
            request, _, document = message.partition(MESSAGE_SEPARATOR)
            output = json.loads(observation["output"])
            answer = output.get("content") if isinstance(output, dict) else None
            if not answer:  # e.g. a tool call instead of a summary
                print(f"skipped {observation_id}: the output is not a text answer")
                continue

            cases.append(
                Case(
                    trace_id=observation["traceId"],
                    request=request.strip(),
                    document=document,
                    answer=answer.strip(),
                    labels={c: first[c]["value"] for c in self.criteria if c in first},
                    key_points=parse_key_points(first["coverage"].get("comment")) if "coverage" in first else [],
                )
            )
        return cases
