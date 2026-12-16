#!/usr/bin/env bash
# Run on YOUR LAPTOP. Deletes the VM and its disk so you stop paying for the GPU.
set -euo pipefail
source "$(dirname "$0")/00_config.sh"
gcloud compute instances delete "$VM_NAME" --zone="$ZONE"
