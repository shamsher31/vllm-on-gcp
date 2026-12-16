#!/usr/bin/env bash
# Run on YOUR LAPTOP. Opens only the SSH tunnel (no shell), so localhost:8000 reaches vLLM on the VM.
# Leave this terminal open. Stop with Ctrl+C.
set -euo pipefail
source "$(dirname "$0")/00_config.sh"
echo "Tunnel: localhost:$PORT  ->  $VM_NAME:$PORT   (Ctrl+C to close)"
gcloud compute ssh "$VM_NAME" --zone="$ZONE" -- -N -L "$PORT:localhost:$PORT"
