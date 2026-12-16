#!/usr/bin/env bash
# Run on YOUR LAPTOP while the SSH tunnel is open (or on the VM in a second terminal).
set -euo pipefail
source "$(dirname "$0")/00_config.sh"
URL="http://localhost:$PORT"

echo "== Models =="
curl -s "$URL/v1/models"; echo

echo "== Chat completion =="
curl -s "$URL/v1/chat/completions" \
  -H "Content-Type: application/json" \
  -d "{
    \"model\": \"$MODEL\",
    \"messages\": [{\"role\": \"user\", \"content\": \"Explain the KV cache in two sentences.\"}],
    \"max_tokens\": 120
  }"
echo
