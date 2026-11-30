"""Sources of annotated cases for the export."""

from pathlib import Path

from pydantic import TypeAdapter

from eval.dataset.schema import Case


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


class LangfuseSource(Source):
    """Annotated traces from the Langfuse instance on meduse."""

    name = "langfuse"
    criteria = []  # TODO: names of the Langfuse score configs

    def fetch(self) -> list[Case]:
        raise NotImplementedError("Langfuse source not implemented yet; use --source fake")
