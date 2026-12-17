#!/usr/bin/env bash
# Settings for the local run (vLLM on CPU inside an Ubuntu VM managed by Colima).
# Every value can be overridden from the environment, for example:
#   VM_MEMORY=12 bash local/01_start_vm.sh
#
# To point the shared test and demo scripts at the local server, load these
# settings into your terminal first:
#   source local/config.sh

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"

# Name of the Colima profile (one profile = one VM). A separate profile means
# your normal Colima / Docker setup is left alone.
export COLIMA_PROFILE="${COLIMA_PROFILE:-vllm-local}"

# VM size. The model needs about 1 GB for weights plus the KV cache below.
export VM_CPUS="${VM_CPUS:-6}"
export VM_MEMORY="${VM_MEMORY:-8}"     # GB
export VM_DISK="${VM_DISK:-40}"        # GB

# A small open model (450M parameters, text and images) that is usable on CPU and
# needs no Hugging Face account. The Google Cloud run uses google/gemma-3-1b-it;
# to use that here too: MODEL=google/gemma-3-1b-it (it needs local/set_hf_token.sh).
export MODEL="${MODEL:-LiquidAI/LFM2.5-VL-450M}"
export PORT="${PORT:-8000}"

# CPU is far slower than a GPU, so keep the context window and KV cache small.
export MAX_MODEL_LEN="${MAX_MODEL_LEN:-2048}"
export KV_CACHE_GB="${KV_CACHE_GB:-2}"

# Run a command inside the VM.
# "colima ssh" tries to enter the same folder inside the VM as the one you are in
# on the Mac. macOS can block the VM from reading folders such as Documents,
# Desktop and Downloads ("Operation not permitted"), so start from / instead.
# For the same reason the scripts below never read this repo from inside the VM:
# anything the VM needs is sent to it over the SSH connection.
vm() { (cd / && colima ssh --profile "$COLIMA_PROFILE" -- "$@"); }
