#!/usr/bin/env bash
# Runs INSIDE THE VM (local/02_install_vllm.sh copies it there as ~/vm_install.sh).
# Installs uv and the CPU build of vLLM in a virtual environment at ~/vllm-env.
set -euo pipefail

# libnuma1 and g++ are needed by vLLM on CPU: the first to load its compiled part,
# the second because PyTorch compiles parts of the model when the server starts.
echo "== Installing system packages =="
sudo apt-get update -y -q
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends \
  libnuma1 libtcmalloc-minimal4 g++ jq tmux curl ca-certificates

echo "== Installing uv =="
export PATH="$HOME/.local/bin:$PATH"
if ! command -v uv >/dev/null 2>&1; then
  curl -LsSf https://astral.sh/uv/install.sh | sh
fi

echo "== Creating the Python environment =="
cd "$HOME"
uv venv --python 3.12 --seed --managed-python --allow-existing vllm-env
source "$HOME/vllm-env/bin/activate"

echo "== Finding the CPU build of vLLM for $(uname -m) =="
# The default "pip install vllm" is the GPU (CUDA) build. The CPU build is a
# separate wheel attached to each vLLM release on GitHub.
ARCH="$(uname -m)"
VLLM_WHEEL="$(curl -fsSL https://api.github.com/repos/vllm-project/vllm/releases/latest \
  | jq -r --arg arch "$ARCH" '.assets[] | select((.name | contains("+cpu-")) and (.name | endswith("_" + $arch + ".whl"))) | .browser_download_url' \
  | head -n 1)"
if [ -z "$VLLM_WHEEL" ]; then
  echo "Could not find a CPU wheel for $ARCH in the latest vLLM release."
  echo "See https://docs.vllm.ai/en/latest/getting_started/installation/cpu.html"
  exit 1
fi
echo "$VLLM_WHEEL"

echo "== Installing vLLM (this takes a few minutes) =="
uv pip install "$VLLM_WHEEL" --torch-backend cpu
uv pip install openai

# vllm._C is the compiled CPU part. If it does not load (a missing system library),
# the server only fails later with a confusing error, so check it here.
python -c "import vllm._C" 2>/dev/null || { echo "The compiled CPU part of vLLM did not load:"; python -c "import vllm._C"; exit 1; }
python -c "import vllm; print('vLLM version:', vllm.__version__)"
