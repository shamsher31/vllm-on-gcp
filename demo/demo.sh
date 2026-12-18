#!/usr/bin/env bash
# Run on YOUR LAPTOP during the talk (tunnel open, server running).
# Walks through the demo one step at a time. Press Enter to run each step.
# Tip: keep a second terminal open with:  bash demo/watch_metrics.sh
set -uo pipefail
cd "$(dirname "$0")/.."
source scripts/00_config.sh
URL="http://localhost:$PORT"
export MODEL BASE_URL="$URL/v1"

B=$'\033[1m'; G=$'\033[32m'; D=$'\033[2m'; N=$'\033[0m'
step() { echo; echo "${G}${B}== $1 ==${N}"; [ -n "${2:-}" ] && echo "${D}$2${N}"; }
show() { echo "${B}\$ $*${N}"; }
pause() { read -r -p "${D}[Enter] to run${N}" _; }
pretty() { if command -v jq >/dev/null; then jq "$@"; else python3 -m json.tool; fi; }

clear
echo "${B}vLLM on Google Cloud – live demo${N}"
echo "Server: $URL   Model: $MODEL"

step "1. Which model is the server running?" "vLLM speaks the OpenAI API, so /v1/models works like it does on OpenAI."
show "curl $URL/v1/models"
pause
curl -s "$URL/v1/models" | pretty '.data[] | {id, max_model_len}' 2>/dev/null || curl -s "$URL/v1/models" | pretty

step "2. A normal chat request with curl" "Same JSON as the OpenAI API. Only the URL is different."
BODY="{\"model\":\"$MODEL\",\"messages\":[{\"role\":\"user\",\"content\":\"Explain the KV cache in two short sentences.\"}],\"max_tokens\":120}"
show "curl $URL/v1/chat/completions -d '{...}'"
pause
curl -s "$URL/v1/chat/completions" -H "Content-Type: application/json" -d "$BODY" \
  | pretty '{answer: .choices[0].message.content, usage}' 2>/dev/null \
  || curl -s "$URL/v1/chat/completions" -H "Content-Type: application/json" -d "$BODY" | pretty

step "3. The official OpenAI Python client, streaming" "Only base_url changes. Tokens appear as they are decoded, one step at a time."
show "python3 examples/chat_client.py"
pause
python3 examples/chat_client.py

step "4. One user at a time" "Baseline: how fast is a single request?"
show "python3 examples/load_test.py --users 1"
pause
python3 examples/load_test.py --users 1

step "5. 32 users at the same time" "Watch the metrics terminal: running jumps to 32 (continuous batching), KV cache goes up (PagedAttention)."
show "python3 examples/load_test.py --users 32"
pause
python3 examples/load_test.py --users 32

step "6. Push harder: 256 users, longer answers" "With a small model the L4 has lots of room. Compare total tokens/s with step 4."
show "python3 examples/load_test.py --users 256 --max-tokens 512"
pause
python3 examples/load_test.py --users 256 --max-tokens 512

step "7. Raw Prometheus metrics" "This is what you would put on a Grafana dashboard in production."
show "curl -s $URL/metrics | grep -E 'num_requests_(running|waiting)|cache_usage_perc|generation_tokens_total'"
pause
curl -s "$URL/metrics" | grep -E '^vllm:(num_requests_(running|waiting)|(kv|gpu)_cache_usage_perc|generation_tokens_total)'

echo; echo "${G}${B}Demo done.${N} Full guide: step-by-step.md"
