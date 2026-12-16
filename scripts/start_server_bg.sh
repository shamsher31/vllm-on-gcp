#!/usr/bin/env bash
# Run ON THE VM. Starts vLLM in a background tmux session called "vllm"
# and waits until the server is ready. Use this before the talk.
#   See the log:   tmux attach -t vllm   (leave again: Ctrl+B then D)
#   Stop server:   tmux kill-session -t vllm
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/00_config.sh"

if [ -z "${HF_TOKEN:-}" ]; then
  echo "HF_TOKEN is not set. Run: export HF_TOKEN=hf_xxx"
  exit 1
fi
if ! command -v tmux >/dev/null 2>&1; then
  sudo apt-get update -qq && sudo apt-get install -y -qq tmux
fi
if tmux has-session -t vllm 2>/dev/null; then
  echo "A tmux session 'vllm' already exists. Stop it first: tmux kill-session -t vllm"
  exit 1
fi

tmux new-session -d -s vllm -e HF_TOKEN="$HF_TOKEN" "bash '$SCRIPT_DIR/03_start_server.sh'; echo 'Server stopped. Press Enter.'; read"
echo "Started vLLM in tmux session 'vllm'. Waiting for it to be ready..."

for i in $(seq 1 180); do
  if curl -sf "http://localhost:$PORT/health" >/dev/null 2>&1; then
    echo "Ready after ~$((i * 5)) s: http://localhost:$PORT  (model: $MODEL)"
    exit 0
  fi
  if ! tmux has-session -t vllm 2>/dev/null; then
    echo "The server exited. Check the log: tail -n 50 ~/vllm.log"
    exit 1
  fi
  sleep 5
done
echo "Not ready after 15 minutes. Check: tmux attach -t vllm"
exit 1
