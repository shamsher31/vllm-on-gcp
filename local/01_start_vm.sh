#!/usr/bin/env bash
# Run on YOUR MAC. Creates (or starts) an Ubuntu VM with Colima. Free: it runs on your own machine.
set -euo pipefail
source "$(dirname "$0")/config.sh"
# Run colima from / : macOS can block the VM from reading folders such as Documents,
# and colima then prints "Operation not permitted".
cd /

if ! command -v colima >/dev/null 2>&1; then
  echo "Colima is not installed. Install it with: brew install colima"
  exit 1
fi

if colima status --profile "$COLIMA_PROFILE" >/dev/null 2>&1; then
  echo "The VM '$COLIMA_PROFILE' is already running."
else
  echo "== Starting the VM '$COLIMA_PROFILE' ($VM_CPUS CPUs, $VM_MEMORY GB RAM, $VM_DISK GB disk) =="
  # The size flags only apply the first time; later starts reuse the existing VM.
  # Colima switches the active Docker context to the new VM. Put it back afterwards,
  # so your usual "docker" commands keep pointing where they did.
  PREV_CONTEXT="$(docker context show 2>/dev/null || true)"
  colima start --profile "$COLIMA_PROFILE" --cpu "$VM_CPUS" --memory "$VM_MEMORY" --disk "$VM_DISK"
  if [ -n "$PREV_CONTEXT" ] && [ "$PREV_CONTEXT" != "colima-$COLIMA_PROFILE" ]; then
    docker context use "$PREV_CONTEXT" >/dev/null 2>&1 || true
  fi
fi

echo
vm sh -c 'echo "VM is up: $(. /etc/os-release && echo "$PRETTY_NAME"), $(uname -m), $(nproc) CPUs, $(free -g | awk "/Mem:/ {print \$2}") GB RAM"'
echo "Next: bash local/02_install_vllm.sh"
