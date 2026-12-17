#!/usr/bin/env bash
# Run on YOUR MAC. Shows the end of the vLLM server log from the VM. Add -f to follow it.
source "$(dirname "$0")/config.sh"
vm sh -c "tail -n 40 ${1:-} ~/vllm.log"
