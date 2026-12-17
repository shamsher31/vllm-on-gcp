#!/usr/bin/env bash
# Run on YOUR MAC, in your own terminal. Saves your Hugging Face token inside the VM,
# at the place the Hugging Face library reads by default. The token is typed with
# hidden input and is not written anywhere on the Mac.
set -euo pipefail
source "$(dirname "$0")/config.sh"

read -r -s -p "Paste your Hugging Face token (hf_...), then press Enter: " TOKEN
echo
if [[ "$TOKEN" != hf_* ]]; then
  echo "That does not look like a Hugging Face token (it should start with hf_). Nothing was saved."
  exit 1
fi

printf '%s' "$TOKEN" | vm sh -c 'umask 077 && mkdir -p ~/.cache/huggingface && cat > ~/.cache/huggingface/token'
unset TOKEN
echo "Token saved in the VM ($COLIMA_PROFILE). Next: bash local/03_start_server.sh"
