#!/usr/bin/env bash
# Shared settings. Edit these, then run: source scripts/00_config.sh

# Your Google Cloud project ID (see: gcloud projects list)
export PROJECT_ID="${PROJECT_ID:-your-project-id}"

# A zone that has NVIDIA L4 GPUs. Check with:
#   gcloud compute accelerator-types list --filter="name=nvidia-l4" --format="value(zone)"
export ZONE="${ZONE:-us-central1-a}"

# VM settings
export VM_NAME="${VM_NAME:-vllm-demo}"
export MACHINE_TYPE="${MACHINE_TYPE:-g2-standard-8}"   # 8 vCPU, 32 GB RAM, 1x NVIDIA L4 (24 GB)
export DISK_SIZE="${DISK_SIZE:-100GB}"

# Deep Learning VM image with CUDA and the NVIDIA driver.
# List current families with:
#   gcloud compute images list --project=deeplearning-platform-release \
#     --filter="family~common-cu" --format="value(family)" | sort -u
export IMAGE_FAMILY="${IMAGE_FAMILY:-common-cu129-ubuntu-2404-nvidia-580}"
export IMAGE_PROJECT="deeplearning-platform-release"

# Model to serve: Liquid AI LFM2.5-VL, 450M parameters, text and images (~1 GB download).
# It is an open model, so no Hugging Face account or token is needed.
# For a gated model such as Gemma, see step-by-step.md "Try other models".
export MODEL="${MODEL:-LiquidAI/LFM2.5-VL-450M}"
export MAX_MODEL_LEN="${MAX_MODEL_LEN:-8192}"
export PORT="${PORT:-8000}"
