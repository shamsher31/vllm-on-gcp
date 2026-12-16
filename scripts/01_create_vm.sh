#!/usr/bin/env bash
# Run on YOUR LAPTOP (or Cloud Shell). Creates a VM with one NVIDIA L4 GPU.
set -euo pipefail
source "$(dirname "$0")/00_config.sh"

gcloud config set project "$PROJECT_ID"
gcloud services enable compute.googleapis.com

# Add --provisioning-model=SPOT below for a cheaper VM that Google may stop at any time.
gcloud compute instances create "$VM_NAME" \
  --zone="$ZONE" \
  --machine-type="$MACHINE_TYPE" \
  --image-family="$IMAGE_FAMILY" \
  --image-project="$IMAGE_PROJECT" \
  --boot-disk-size="$DISK_SIZE" \
  --boot-disk-type=pd-balanced \
  --maintenance-policy=TERMINATE \
  --metadata=install-nvidia-driver=True

echo
echo "VM created. Wait 2-3 minutes for the driver to finish, then connect with:"
echo "  gcloud compute ssh $VM_NAME --zone=$ZONE -- -L $PORT:localhost:$PORT"
