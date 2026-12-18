#!/usr/bin/env bash
# Run ON THE VM. Starts the OpenAI-compatible vLLM server.
# Tip: run it inside tmux so it keeps running if SSH drops:
#   tmux new -s vllm   (detach: Ctrl+B then D, come back: tmux attach -t vllm)
set -euo pipefail
source "$(dirname "$0")/00_config.sh"
source "$HOME/vllm-env/bin/activate"

# The default model is open and needs no Hugging Face token.
# A gated model (Gemma, Llama, ...) needs one. Either set it once per session:
#   export HF_TOKEN=hf_xxx
# or save it on the VM from your laptop with: bash scripts/set_hf_token.sh

# --host 127.0.0.1 keeps the API private. We reach it through the SSH tunnel.
vllm serve "$MODEL" \
  --host 127.0.0.1 \
  --port "$PORT" \
  --max-model-len "$MAX_MODEL_LEN" \
  --gpu-memory-utilization 0.90 \
  2>&1 | tee "$HOME/vllm.log"
