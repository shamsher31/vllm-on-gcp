#!/usr/bin/env bash
# Run ON THE VM. Installs uv and vLLM in a virtual environment at ~/vllm-env.
set -euo pipefail

echo "== Checking the GPU =="
if ! nvidia-smi; then
  echo "nvidia-smi failed. The driver may still be installing. Wait a minute and try again."
  exit 1
fi

echo "== Installing uv =="
if ! command -v uv >/dev/null 2>&1; then
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi

echo "== Creating the Python environment =="
cd "$HOME"
uv venv --python 3.12 --seed vllm-env
source "$HOME/vllm-env/bin/activate"

echo "== Installing vLLM (this takes a few minutes) =="
uv pip install vllm --torch-backend=auto
uv pip install openai

python -c "import vllm; print('vLLM version:', vllm.__version__)"
echo
echo "Done. Next: bash scripts/03_start_server.sh"
