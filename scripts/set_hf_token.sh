#!/usr/bin/env bash
# Run on YOUR LAPTOP, in your own terminal, after the VM exists.
# Asks for your Hugging Face token (hidden input) and saves it on the VM at
# ~/.cache/huggingface/token, where vLLM finds it by itself.
# The token is not written to your laptop's disk or your shell history.
set -euo pipefail
source "$(dirname "$0")/00_config.sh"

read -r -s -p "Paste your Hugging Face token (hf_...), then press Enter: " TOKEN
echo
if [[ "$TOKEN" != hf_* ]]; then
  echo "That does not look like a Hugging Face token (it should start with hf_). Nothing was saved."
  exit 1
fi

printf '%s' "$TOKEN" | gcloud compute ssh "$VM_NAME" --zone="$ZONE" --project="$PROJECT_ID" --quiet \
  --command 'umask 077 && mkdir -p ~/.cache/huggingface && cat > ~/.cache/huggingface/token'
unset TOKEN
echo "Token saved on the VM ($VM_NAME). Next: start the server."
