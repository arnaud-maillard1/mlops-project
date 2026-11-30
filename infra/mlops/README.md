# MLOps Stack

Langfuse tracing for the LLM service.

## Quick Start

```bash
# 1. Start Langfuse
cd infra/mlops
docker compose -f compose.langfuse.yaml up -d

# 2. Create API keys at http://localhost:3001 (or via SSH tunnel)
cp secrets/langfuse.env.example secrets/langfuse.env

# 3. Restart LiteLLM with tracing
cd ../service
docker compose -f compose.yaml -f ../mlops/compose.tracing.yaml up -d litellm
```

⚠️ Always use `-f ../mlops/compose.tracing.yaml` when restarting LiteLLM, otherwise tracing is disabled.
