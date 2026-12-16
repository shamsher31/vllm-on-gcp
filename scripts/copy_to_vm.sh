#!/usr/bin/env bash
# Run on YOUR LAPTOP. Copies this repo to the VM (handy before the repo is public on GitHub).
set -euo pipefail
source "$(dirname "$0")/00_config.sh"
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
gcloud compute scp --recurse --zone="$ZONE" "$REPO_DIR" "$VM_NAME":~/
echo "Copied to $VM_NAME:~/$(basename "$REPO_DIR")"
