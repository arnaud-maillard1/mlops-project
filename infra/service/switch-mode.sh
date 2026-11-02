#!/usr/bin/env bash
# Switch the LLM backend between "standard" (both GPUs) and "solo" (RTX PRO 5000 only).
set -euo pipefail
cd "$(dirname "$0")"

mode="${1:-}"
case "$mode" in
  standard) other="solo" ;;
  solo)     other="standard" ;;
  *) echo "Usage: $0 standard|solo" >&2; exit 1 ;;
esac

echo "Stopping vllm-${other} (if running)..."
docker compose --profile "$other" rm -sf "vllm-${other}"

echo "Starting vllm-${mode}..."
docker compose --profile "$mode" up -d "vllm-${mode}"

echo "Waiting for the model to load (can take several minutes)..."
deadline=$((SECONDS + 1800))
until curl -fs http://127.0.0.1:8000/health > /dev/null; do
  if (( SECONDS > deadline )); then
    echo "Timeout: check 'docker compose logs vllm-${mode}'" >&2
    exit 1
  fi
  sleep 10
done
echo "Mode '${mode}' is ready."
