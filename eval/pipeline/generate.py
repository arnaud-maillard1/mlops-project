"""Generate the summaries of the validation set with the configuration of params.yaml.

Writes out/answers.jsonl, one line {"trace_id": ..., "answer": ...} per case.
"""

import json
from pathlib import Path

from eval.dataset.schema import load_cases
from eval.pipeline.llm import chat
from eval.pipeline.params import load_params

OUT = Path("out/answers.jsonl")


def prepare_messages(request: str, document: str, generation: dict) -> list[dict]:
    user = generation["user_template"].replace("{{request}}", request).replace("{{document}}", document)
    messages = [{"role": "user", "content": user}]
    if generation["system_prompt"]:  # an empty system prompt is not sent
        messages.insert(0, {"role": "system", "content": generation["system_prompt"]})
    return messages


def main() -> None:
    params = load_params()
    generation = params["generation"]
    cases = load_cases(Path("datasets") / params["dataset"]["version"] / "val.jsonl")

    OUT.parent.mkdir(exist_ok=True)
    with OUT.open("w", encoding="utf-8") as f:
        for i, case in enumerate(cases, 1):
            answer = chat(
                prepare_messages(case.request, case.document, generation),
                generation["temperature"],
                generation["max_tokens"],
                generation["reasoning"],
                seed=generation.get("seed"),  # optional in params.yaml
            )
            f.write(json.dumps({"trace_id": case.trace_id, "answer": answer}, ensure_ascii=False) + "\n")
            print(f"{i}/{len(cases)} {case.trace_id}")


if __name__ == "__main__":
    main()
