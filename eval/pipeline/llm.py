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


def chat(messages: list[dict], temperature: float, max_tokens: int, reasoning: bool) -> str:
    """Send the messages and return the text of the answer (without the reasoning)."""
    response = _client().chat.completions.create(
        model=MODEL,
        messages=messages,
        temperature=temperature,
        max_tokens=max_tokens,
        # TODO: tag the request as evaluation traffic (metadata.env = eval, see docs/ci-cd.md)
        # once Langfuse runs and we can check how the tag reaches the trace.
        extra_body={"chat_template_kwargs": {"enable_thinking": reasoning}},
    )
    return response.choices[0].message.content or ""
