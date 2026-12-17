#!/usr/bin/env bash
# Run on YOUR MAC. Stops the server and the VM.
#   bash local/99_cleanup.sh            stop the VM, keep it (fast to start again)
#   bash local/99_cleanup.sh --delete   delete the VM and everything in it (model download included)
set -euo pipefail
source "$(dirname "$0")/config.sh"
# Run colima from / : macOS can block the VM from reading folders such as Documents,
# and colima then prints "Operation not permitted".
cd /

if [ "${1:-}" = "--delete" ]; then
  colima delete --profile "$COLIMA_PROFILE" --data --force
  echo "VM '$COLIMA_PROFILE' deleted."
else
  colima stop --profile "$COLIMA_PROFILE"
  echo "VM '$COLIMA_PROFILE' stopped. Start again: bash local/01_start_vm.sh && bash local/03_start_server.sh"
  echo "To remove it completely: bash local/99_cleanup.sh --delete"
fi
