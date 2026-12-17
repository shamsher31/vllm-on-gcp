#!/usr/bin/env bash
# Runs INSIDE THE VM (local/03_start_server.sh copies it there as ~/vm_serve.sh). Starts the vLLM server on CPU.
set -euo pipefail
: "${MODEL:?}" "${PORT:?}" "${MAX_MODEL_LEN:?}" "${KV_CACHE_GB:?}"
source "$HOME/vllm-env/bin/activate"

# TCMalloc is the memory allocator the vLLM docs recommend for CPU serving.
TC_PATH="$(find /usr/lib -name 'libtcmalloc_minimal.so.4' 2>/dev/null | head -n 1)"
if [ -n "$TC_PATH" ]; then export LD_PRELOAD="$TC_PATH${LD_PRELOAD:+:$LD_PRELOAD}"; fi

# Memory (GiB) set aside for the KV cache. On a GPU this is --gpu-memory-utilization.
export VLLM_CPU_KVCACHE_SPACE="$KV_CACHE_GB"

# --host 127.0.0.1 keeps the API private to this machine. Colima forwards the port to the Mac.
# --dtype bfloat16 because float16 is unreliable on CPU.
vllm serve "$MODEL" \
  --host 127.0.0.1 \
  --port "$PORT" \
  --max-model-len "$MAX_MODEL_LEN" \
  --dtype bfloat16 \
  2>&1 | tee "$HOME/vllm.log"
