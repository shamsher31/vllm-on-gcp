#!/usr/bin/env bash
# Run on YOUR LAPTOP 10 minutes before the talk. Checks everything the demo needs.
source "$(dirname "$0")/../scripts/00_config.sh"
URL="${URL:-http://localhost:$PORT}"
PASS=0; FAIL=0
ok()   { echo "  [ok]   $1"; PASS=$((PASS + 1)); }
bad()  { echo "  [FAIL] $1"; echo "         fix: $2"; FAIL=$((FAIL + 1)); }

echo "Preflight for the vLLM demo ($URL)"

command -v curl >/dev/null && ok "curl installed" || bad "curl missing" "install curl"
command -v python3 >/dev/null && ok "python3 installed" || bad "python3 missing" "install Python 3.9+"
python3 -c "import openai" 2>/dev/null && ok "openai Python package installed" \
  || bad "openai package missing" "pip install -r requirements.txt"

if curl -sf "$URL/health" >/dev/null; then
  ok "server is up (tunnel works)"
else
  bad "cannot reach $URL/health" "start the tunnel: bash scripts/tunnel.sh   and check the server on the VM"
fi

MODELS="$(curl -sf "$URL/v1/models" 2>/dev/null)"
if echo "$MODELS" | grep -q "\"$MODEL\""; then
  ok "model loaded: $MODEL"
else
  bad "model $MODEL not found in /v1/models" "check MODEL in scripts/00_config.sh matches the server"
fi

REPLY="$(curl -sf -m 60 "$URL/v1/chat/completions" -H "Content-Type: application/json" \
  -d "{\"model\":\"$MODEL\",\"messages\":[{\"role\":\"user\",\"content\":\"Say hello in 3 words.\"}],\"max_tokens\":20}" 2>/dev/null)"
if echo "$REPLY" | grep -q '"choices"'; then
  ok "test chat request answered (this also warms up the server)"
else
  bad "chat request failed" "look at the server log on the VM: tail -n 50 ~/vllm.log"
fi

if curl -sf "$URL/metrics" | grep -q '^vllm:num_requests_running'; then
  ok "metrics endpoint works"
else
  bad "metrics not found" "check the vLLM version and $URL/metrics"
fi

echo
if [ "$FAIL" -eq 0 ]; then echo "All $PASS checks passed. Ready for the demo."; else echo "$FAIL check(s) failed."; exit 1; fi
