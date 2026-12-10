"""Judge the generated summaries with the judge of params.yaml.

Reads out/answers.jsonl and writes out/verdicts.jsonl, one line per case:
{"trace_id": ..., "verdict": {"fidelity": true, ...}, "raw": ...}
The verdict holds the value given by the judge for each criterion of the case labels,
or null when the answer of the judge is unreadable or misses the criterion.
"""

import json
import re
from pathlib import Path

from eval.dataset.schema import Case, load_cases
from eval.pipeline.llm import chat
from eval.pipeline.params import load_params

ANSWERS = Path("out/answers.jsonl")
OUT = Path("out/verdicts.jsonl")


def count_words(text: str) -> int:
    """Words of the summary as the annotators count them: Markdown symbols (#, *, |, -...) are not words."""
    return sum(1 for token in text.split() if re.search(r"\w", token))


def prepare_judge_prompt(case: Case, summary: str, judge: dict) -> str:
    key_points = "\n".join(f"- {point}" for point in case.key_points)
    return (
        judge["prompt"]
        .replace("{{document}}", case.document)
        .replace("{{key_points}}", key_points)
        .replace("{{summary}}", summary)
        .replace("{{word_count}}", str(count_words(summary)))  # LLMs count words badly
    )


def judge_summary(case: Case, summary: str, judge: dict) -> tuple[dict, str]:
    """Return the verdict per criterion and the raw answer of the judge."""
    raw = chat(
        [{"role": "user", "content": prepare_judge_prompt(case, summary, judge)}],
        judge["temperature"],
        judge["max_tokens"],
        judge["reasoning"],
    )
    try:
        # the model often wraps the JSON in ```json fences: keep only the object
        answer = json.loads(raw[raw.find("{") : raw.rfind("}") + 1])
    except json.JSONDecodeError:
        # an unescaped quote in a supporting quote breaks the JSON: read the verdicts alone
        answer = {name: value == "true" for name, value in re.findall(r'"(\w+)"\s*:\s*(true|false)\b', raw)}
    return {criterion: answer.get(criterion) for criterion in case.labels}, raw


def main() -> None:
    params = load_params()
    judge = params["judge"]
    cases = load_cases(Path("datasets") / params["dataset"]["version"] / "val.jsonl")
    with ANSWERS.open(encoding="utf-8") as f:
        answers = {line["trace_id"]: line["answer"] for line in map(json.loads, f)}

    with OUT.open("w", encoding="utf-8") as f:
        for i, case in enumerate(cases, 1):
            verdict, raw = judge_summary(case, answers[case.trace_id], judge)
            f.write(json.dumps({"trace_id": case.trace_id, "verdict": verdict, "raw": raw}, ensure_ascii=False) + "\n")
            print(f"{i}/{len(cases)} {case.trace_id} {verdict}")


if __name__ == "__main__":
    main()
