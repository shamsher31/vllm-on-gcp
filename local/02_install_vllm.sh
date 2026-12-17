#!/usr/bin/env bash
# Run on YOUR MAC. Installs vLLM (CPU build) inside the VM. Takes a few minutes.
set -euo pipefail
source "$(dirname "$0")/config.sh"
vm sh -c 'cat > ~/vm_install.sh' < "$REPO_DIR/local/vm_install.sh"
vm sh -c 'bash ~/vm_install.sh'
echo "Next: bash local/03_start_server.sh"
