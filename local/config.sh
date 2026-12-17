#!/usr/bin/env bash
# Settings for the local run (vLLM on CPU inside an Ubuntu VM managed by Colima).
# Every value can be overridden from the environment, for example:
#   VM_MEMORY=12 bash local/01_start_vm.sh

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Name of the Colima profile (one profile = one VM). A separate profile means
# your normal Colima / Docker setup is left alone.
export COLIMA_PROFILE="${COLIMA_PROFILE:-vllm-local}"

# VM size. The 1B model needs about 2 GB for weights plus the KV cache below.
export VM_CPUS="${VM_CPUS:-6}"
export VM_MEMORY="${VM_MEMORY:-8}"     # GB
export VM_DISK="${VM_DISK:-40}"        # GB

# Same model and port as the Google Cloud run, so demo/ and examples/ work unchanged.
export MODEL="${MODEL:-google/gemma-3-1b-it}"
export PORT="${PORT:-8000}"

# CPU is far slower than a GPU, so keep the context window and KV cache small.
export MAX_MODEL_LEN="${MAX_MODEL_LEN:-2048}"
export KV_CACHE_GB="${KV_CACHE_GB:-2}"

# Run a command inside the VM.
vm() { colima ssh --profile "$COLIMA_PROFILE" -- "$@"; }
