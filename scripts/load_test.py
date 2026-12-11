"""Load test: measure P50/P95 latency with concurrent users.

Sends 4 × 10 requests to the LLM API, then fetches latency percentiles
from Langfuse Metrics API.

Usage:
    VERIFY_SSL=false uv run python scripts/load_test.py

Prerequisites:
    - VPN connection to HEIG-VD network (for meduse access)
    - Secrets in infra/mlops/secrets/:
        - litellm.env: MEDUSE_API_KEY
        - langfuse.env: LANGFUSE_HOST, LANGFUSE_PUBLIC_KEY, LANGFUSE_SECRET_KEY
"""

import asyncio
import os
import time
from datetime import datetime, timezone
from pathlib import Path

import httpx
import httpx2
from dotenv import load_dotenv
from openai import AsyncOpenAI

ROOT = Path(__file__).parents[1]
load_dotenv(ROOT / "infra/mlops/secrets/langfuse.env")  # Langfuse keys
load_dotenv(ROOT / "infra/mlops/secrets/litellm.env")  # MEDUSE_API_KEY
os.environ.setdefault("MEDUSE_API_KEY", os.environ.get("LITELLM_MASTER_KEY", ""))

# Config
USERS = 4
REQUESTS_PER_USER = 10
TAG = "load-test"
# Their is no certification on the meduse server so we need to disable SSL verification
VERIFY_SSL = os.environ.get("VERIFY_SSL", "true").lower() != "false"


async def worker(client: AsyncOpenAI, n: int) -> None:
    for _ in range(n):
        await client.chat.completions.create(
            model="main",
            messages=[{"role": "user", "content": "Explain MLOps in one sentence."}],
            max_tokens=50,
            extra_body={"metadata": {"tags": [TAG]}},
        )


async def run_load_test() -> tuple[datetime, datetime]:
    http_client = httpx2.AsyncClient(verify=VERIFY_SSL)
    client = AsyncOpenAI(
        base_url=os.environ.get("LLM_BASE_URL", "https://meduse.einet.ad.eivd.ch:8443/v1"),
        api_key=os.environ["MEDUSE_API_KEY"],
        http_client=http_client,
    )
    print(f"Sending {USERS} × {REQUESTS_PER_USER} requests...")
    start = datetime.now(timezone.utc)
    await asyncio.gather(*[worker(client, REQUESTS_PER_USER) for _ in range(USERS)])
    end = datetime.now(timezone.utc)
    print("Done.")
    await http_client.aclose()
    return start, end

# Note: the start and end timestamps are used to filter the Langfuse traces to be loaded
def fetch_metrics(start: datetime, end: datetime) -> None:
    import json

    query = json.dumps({
        "view": "observations",
        "metrics": [
            {"measure": "latency", "aggregation": "p50"},
            {"measure": "latency", "aggregation": "p95"},
        ],
        "fromTimestamp": start.isoformat().replace("+00:00", "Z"),
        "toTimestamp": end.isoformat().replace("+00:00", "Z"),
    })
    resp = httpx.get(
        os.environ.get("LANGFUSE_HOST", "https://meduse.einet.ad.eivd.ch:3443")
        + "/api/public/v2/metrics",
        params={"query": query},
        auth=(os.environ["LANGFUSE_PUBLIC_KEY"], os.environ["LANGFUSE_SECRET_KEY"]),
        timeout=30,
        verify=VERIFY_SSL,
    )
    resp.raise_for_status()
    row = resp.json().get("data", [{}])[0]
    print(f"P50: {row.get('p50_latency', 0) / 1000:.2f}s")
    print(f"P95: {row.get('p95_latency', 0) / 1000:.2f}s")


if __name__ == "__main__":
    start, end = asyncio.run(run_load_test())
    print("Waiting 5s for Langfuse ingestion...")
    time.sleep(5)
    fetch_metrics(start, end)
