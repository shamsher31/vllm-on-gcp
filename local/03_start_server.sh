#!/usr/bin/env bash
# Run on YOUR MAC. Starts vLLM inside the VM (in tmux, so it keeps running) and waits until it answers.
set -euo pipefail
source "$(dirname "$0")/config.sh"
URL="http://localhost:$PORT"

if curl -sf "$URL/health" >/dev/null 2>&1; then
  echo "A server is already answering at $URL."
  exit 0
fi

# Gemma is gated: it needs a token. Other models may not.
if [[ "$MODEL" == google/* ]] && ! vm sh -c 'test -s ~/.cache/huggingface/token' 2>/dev/null; then
  echo "No Hugging Face token found in the VM. Run: bash local/set_hf_token.sh"
  exit 1
fi

vm tmux kill-session -t vllm 2>/dev/null || true
vm sh -c 'cat > ~/vm_serve.sh' < "$REPO_DIR/local/vm_serve.sh"
vm tmux new-session -d -s vllm \
  "MODEL='$MODEL' PORT='$PORT' MAX_MODEL_LEN='$MAX_MODEL_LEN' KV_CACHE_GB='$KV_CACHE_GB' bash \$HOME/vm_serve.sh; echo 'Server stopped. Press Enter.'; read"

echo "Starting vLLM with $MODEL. The first start downloads the model and warms it up, which takes a few minutes on CPU."
for i in $(seq 1 180); do
  if curl -sf "$URL/health" >/dev/null 2>&1; then
    echo "Ready: $URL/v1   (log: bash local/logs.sh)"
    exit 0
  fi
  # "[v]llm" stops pgrep from matching its own command line.
  if [ "$i" -gt 3 ] && ! vm sh -c 'pgrep -f "[v]llm serve" >/dev/null' 2>/dev/null; then
    echo "The server exited. Lines from the log that mention an error:"
    vm sh -c 'grep -E "^[A-Za-z.]*(Error|Exception)|Killed|gated|401 |403 " ~/vllm.log | sort -u | tail -n 8' 2>/dev/null || true
    echo "Full log: bash local/logs.sh"
    exit 1
  fi
  sleep 5
done
echo "Still not ready after 15 minutes. Check the log: bash local/logs.sh"
exit 1
