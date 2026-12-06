"""Call the served model through LiteLLM (OpenAI-compatible API).

Environment variables (see eval/README.md):
    MEDUSE_API_KEY  LiteLLM key (never in Git)
    LLM_BASE_URL    optional, to use another LiteLLM than meduse's
"""

import os
from functools import cache

from openai import OpenAI

MODEL = "main"  # alias served by LiteLLM, whatever model vLLM serves behind it


@cache
def _client() -> OpenAI:
    base_url = os.environ.get("LLM_BASE_URL", "https://meduse.einet.ad.eivd.ch:8443/v1")
    return OpenAI(base_url=base_url, api_key=os.environ["MEDUSE_API_KEY"])


def chat(
    messages: list[dict],
    temperature: float | None,
    max_tokens: int | None,
    reasoning: bool,
    eval_traffic: bool = True,
    seed: int | None = None,
) -> str:
    """Send the messages and return the text of the answer (without the reasoning).

    temperature, max_tokens or seed None: not set, the served model uses its default.
    A fixed seed makes sampling at temperature > 0 repeatable on vLLM (docs/ci-cd.md, Reproducibility).

    eval_traffic tags the Langfuse trace `eval`, to exclude it from the annotation (docs/ci-cd.md).
    Requests that simulate users, to build the dataset, must not be tagged.
    """
    extra_body = {"chat_template_kwargs": {"enable_thinking": reasoning}}
    if eval_traffic:
        extra_body["metadata"] = {"tags": ["eval"]}
    response = _client().chat.completions.create(
        model=MODEL,
        messages=messages,
        temperature=temperature,
        max_tokens=max_tokens,
        seed=seed,
        extra_body=extra_body,
    )
    return response.choices[0].message.content or ""
