#!/usr/bin/env bash
# Run on YOUR LAPTOP (tunnel open) in a second terminal during the demo.
# Prints live numbers from vLLM's /metrics endpoint every second:
#   running  = requests in the current batch   (continuous batching)
#   waiting  = requests queued for memory
#   kv cache = share of PagedAttention blocks in use
URL="${URL:-http://localhost:8000}"
INTERVAL="${INTERVAL:-1}"

printf "%-10s %8s %8s %10s\n" "time" "running" "waiting" "kv cache"
while true; do
  if ! M="$(curl -sf "$URL/metrics")"; then
    printf "%-10s %s\n" "$(date +%H:%M:%S)" "server not reachable at $URL"
    sleep "$INTERVAL"; continue
  fi
  # Sum across engines; works with both kv_cache_usage_perc (new) and gpu_cache_usage_perc (old).
  read -r RUN WAIT KV < <(echo "$M" | awk '
    /^vllm:num_requests_running[{ ]/ { r += $NF }
    /^vllm:num_requests_waiting[{ ]/ { w += $NF }
    /^vllm:(kv|gpu)_cache_usage_perc[{ ]/ { k = $NF }
    END { printf "%d %d %.1f\n", r, w, k * 100 }')
  printf "%-10s %8s %8s %9s%%\n" "$(date +%H:%M:%S)" "$RUN" "$WAIT" "$KV"
  sleep "$INTERVAL"
done
