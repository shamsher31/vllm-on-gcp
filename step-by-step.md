# Run vLLM on Google Cloud (step by step)

This guide shows how to run [vLLM](https://docs.vllm.ai) on a Google Cloud GPU and call it like the OpenAI API.

> **In a hurry?** [README.md](README.md) has the same run as a short list of commands.

It goes with the talk **"Inside vLLM: Serving LLMs Fast and Cheap"** (Google Pune, December 2026).

**What you will build**

```
Your laptop  --SSH tunnel (port 8000)-->  GCP VM: g2-standard-8, 1x NVIDIA L4 (24 GB)
                                           └── vllm serve LiquidAI/LFM2.5-VL-450M
                                               (OpenAI-compatible API on localhost:8000)
```

**Time:** about 20 minutes. **Cost:** you pay for the GPU VM while it runs. Check the current price on the [Compute Engine GPU pricing page](https://cloud.google.com/compute/gpus-pricing) and **delete the VM when you finish** (Step 8).

---

## Before you start

You need:

1. A Google Cloud project with **billing turned on**.
2. The **gcloud CLI** installed and logged in (`gcloud auth login`). You can also use **Cloud Shell** in the browser, which already has gcloud.
3. **GPU quota** for NVIDIA L4 in your region. New projects often have 0.
   - Go to **IAM & Admin → Quotas**, search for `NVIDIA L4 GPUs` (for your region) and `GPUs (all regions)`.
   - If the limit is 0, ask for at least 1. Approval can take from minutes to a day, so do this early.

The model in this guide is [LiquidAI/LFM2.5-VL-450M](https://huggingface.co/LiquidAI/LFM2.5-VL-450M), a small open model (450M parameters, text and images). You do **not** need a Hugging Face account or token for it. You only need one if you switch to a gated model later (see "Try other models").

Get the code and install the laptop-side Python package (used by the examples and demo scripts):

```bash
git clone https://github.com/shamsher31/vllm-on-gcp.git
cd vllm-on-gcp
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
```

---

## Step 1 – Set your settings

Open `scripts/00_config.sh` and change at least `PROJECT_ID`.

Pick a zone that has L4 GPUs. This command lists them:

```bash
gcloud compute accelerator-types list --filter="name=nvidia-l4" --format="value(zone)"
```

From India, an `asia-south1` zone (Mumbai) gives lower latency if it is in the list. Otherwise `us-central1-a` is a safe choice.

You can also set values without editing the file:

```bash
export PROJECT_ID=my-project
export ZONE=asia-south1-a
```

## Step 2 – Create the GPU VM

On your laptop (or Cloud Shell):

```bash
bash scripts/01_create_vm.sh
```

This creates a VM with:

| Setting | Value | Why |
|---|---|---|
| Machine type | `g2-standard-8` | 8 vCPU, 32 GB RAM and 1 NVIDIA L4 GPU (24 GB) |
| Image | Deep Learning VM, `common-cu129-ubuntu-2404-nvidia-580` | Ubuntu with CUDA and the NVIDIA driver |
| Disk | 100 GB, `pd-balanced` | Room for the Python packages and model weights |
| Maintenance | `TERMINATE` | Required for GPU VMs |

> **Tip:** to save money, add `--provisioning-model=SPOT` in `01_create_vm.sh`. Spot VMs are much cheaper, but Google can stop them at any time.

## Step 3 – Connect with an SSH tunnel

```bash
gcloud compute ssh vllm-demo --zone=$ZONE -- -L 8000:localhost:8000
```

The `-L 8000:localhost:8000` part forwards port 8000 on your laptop to port 8000 on the VM. This way the API stays private and you **don't need to open any firewall port**.

On first login, the NVIDIA driver may still be installing. Check the GPU:

```bash
nvidia-smi
```

You should see one **NVIDIA L4** with about 23 GB of memory. If you get an error, wait a minute and try again.

## Step 4 – Install vLLM (on the VM)

Get the repo onto the VM. Either clone it there:

```bash
git clone https://github.com/shamsher31/vllm-on-gcp.git
```

or copy it from your laptop (in a laptop terminal): `bash scripts/copy_to_vm.sh`

Then, on the VM:

```bash
cd vllm-on-gcp
bash scripts/02_install_vllm.sh
```

This installs [uv](https://docs.astral.sh/uv/) (a fast Python package manager), creates a Python 3.12 environment at `~/vllm-env`, and installs vLLM. It takes a few minutes.

## Step 5 – Start the vLLM server (on the VM)

Run the server inside `tmux`, so it keeps running if your SSH connection drops:

```bash
tmux new -s vllm
bash scripts/03_start_server.sh
```

The first start downloads the model weights (about 1 GB for LFM2.5-VL-450M, usually under a minute). Wait until you see a line like:

```
INFO:     Application startup complete.
```

To leave tmux running in the background: press `Ctrl+B`, then `D`. To come back: `tmux attach -t vllm`.

**What the main flags mean**

| Flag | Meaning |
|---|---|
| `--host 127.0.0.1` | Only listen inside the VM. We reach it through the SSH tunnel. |
| `--max-model-len 8192` | Longest prompt + answer in tokens. Lower it to fit more users in memory. |
| `--gpu-memory-utilization 0.90` | Use 90% of GPU memory for the model and the KV cache. |

## Step 6 – Call the API

From your laptop (with the SSH tunnel open), run the test script:

```bash
bash scripts/04_test.sh
```

Or use curl directly:

```bash
curl http://localhost:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "LiquidAI/LFM2.5-VL-450M",
    "messages": [{"role": "user", "content": "Explain the KV cache in two sentences."}],
    "max_tokens": 120
  }'
```

Or use the official OpenAI Python client. Only the `base_url` changes:

```bash
pip install openai
python examples/chat_client.py
```

```python
from openai import OpenAI
client = OpenAI(base_url="http://localhost:8000/v1", api_key="not-needed")
```

This is why vLLM is a "drop-in" replacement: tools that already speak the OpenAI API (LangChain, LlamaIndex, your own apps) work by changing the base URL.

## Step 7 – See continuous batching and PagedAttention at work

Run the load test twice, first with 1 user, then with 32:

```bash
python examples/load_test.py --users 1
python examples/load_test.py --users 32
```

Compare **Total throughput** (tokens/s). With 32 users it should be many times higher, while **Avg speed per user** drops only a little. That is continuous batching: all 32 requests share every GPU step.

While the test runs, watch the server log in tmux (or `tail -f ~/vllm.log` on the VM). Every few seconds vLLM prints a line like:

```
Running: 32 reqs, Waiting: 0 reqs, GPU KV cache usage: 41.2%
```

- **Running** = requests in the current batch (continuous batching).
- **KV cache usage** = share of PagedAttention blocks in use. It rises as answers grow and falls as requests finish.

You can read the same numbers from the Prometheus metrics endpoint:

```bash
curl -s localhost:8000/metrics | grep -E "num_requests_(running|waiting)|cache_usage"
```

Try `--users 256 --max-tokens 1024` to push the GPU harder. With a model this small the L4 has a lot of free memory, so you need many users before requests start **waiting**. With a bigger model (see below) you reach that point much sooner.

## Demo mode (what the speaker runs on stage)

The `demo/` folder turns Steps 6 and 7 into a guided, step-by-step demo. You can use it too.

**Before the talk (on the VM)** – start the server in the background and wait until it is ready:

```bash
bash scripts/start_server_bg.sh
```

**On the laptop, terminal 1** – open the tunnel and leave it running:

```bash
bash scripts/tunnel.sh
```

**On the laptop, terminal 2** – check everything, then run the demo:

```bash
bash demo/preflight.sh     # 7 checks: tools, tunnel, model, a test chat, metrics
bash demo/demo.sh          # press Enter to run each step
```

**On the laptop, terminal 3** – live numbers from the server while the demo runs:

```bash
bash demo/watch_metrics.sh
```

```
time        running  waiting   kv cache
14:15:56          0        0       0.0%
14:15:57         32        0       2.2%
```

`demo/demo.sh` runs these steps, one per Enter:

1. List the model (`/v1/models`)
2. A chat request with curl
3. The OpenAI Python client, streaming
4. Load test with 1 user (baseline)
5. Load test with 32 users (watch **running** jump in terminal 3)
6. Load test with 256 users and longer answers
7. Raw Prometheus metrics

## Step 8 – Clean up (important)

When you are done, delete the VM so you stop paying for the GPU:

```bash
bash scripts/99_cleanup.sh
```

---

## Try other models

Change `MODEL` in `scripts/00_config.sh` on the VM **and** on your laptop (or `export MODEL=<name>` in both places), then restart the server.

| Model | Fits on one L4? | Notes |
|---|---|---|
| `LiquidAI/LFM2.5-VL-450M` | Yes, easily | Default in this guide. About 1 GB, no Hugging Face token needed |
| `Qwen/Qwen2.5-7B-Instruct` | Yes | About 15 GB. No Hugging Face token needed |
| `google/gemma-3-1b-it` | Yes, easily | About 2 GB. Gated: needs a token (below) |
| `google/gemma-3-4b-it` | Yes | Better answers, about 8 GB. Gated: needs a token (below) |
| `meta-llama/Llama-3.1-8B-Instruct` | Yes | Gated: needs a token (below) |
| Bigger models (30B+) | No | Use a bigger GPU (A100 / H100) or several GPUs with `--tensor-parallel-size` |

### Gated models need a Hugging Face token

Some models (Gemma, Llama) ask you to accept a licence before you can download them:

1. Create a free account at [huggingface.co](https://huggingface.co).
2. Open the model's page, for example [google/gemma-3-1b-it](https://huggingface.co/google/gemma-3-1b-it), and accept the licence (Gemma is approved right away).
3. Go to **Settings → Access Tokens**, create a token with **Read** access and copy it (it starts with `hf_`).
4. Give the token to the VM, one of two ways:
   - On the VM, before starting the server: `export HF_TOKEN=hf_xxx`
   - From your laptop: `bash scripts/set_hf_token.sh` (hidden input; saves the token on the VM)

## Troubleshooting

| Problem | What to do |
|---|---|
| `Quota 'NVIDIA_L4_GPUS' exceeded` | Ask for more GPU quota (see "Before you start"). |
| `ZONE_RESOURCE_POOL_EXHAUSTED` | No free L4 in that zone right now. Try another zone from the list in Step 1. |
| Image family not found | Image names change over time. List current ones: `gcloud compute images list --project=deeplearning-platform-release --filter="family~common-cu" --format="value(family)" \| sort -u` and set `IMAGE_FAMILY`. |
| `nvidia-smi` not found or fails | The driver is still installing on first boot. Wait 2–3 minutes. |
| `401` / `403` / "gated repo" error while downloading | The model is gated. Accept its licence and set a token: see "Gated models need a Hugging Face token". |
| `CUDA out of memory` at start | Lower `MAX_MODEL_LEN` (for example `4096`) or use a smaller model. |
| `curl: (7) Failed to connect` | Check the SSH tunnel is still open and the server shows "Application startup complete". |

## Learn more

- vLLM docs: https://docs.vllm.ai
- vLLM paper, "Efficient Memory Management for Large Language Model Serving with PagedAttention": https://arxiv.org/abs/2309.06180
- Create a G2 (L4) VM on Google Cloud: https://cloud.google.com/compute/docs/gpus/create-gpu-vm-g-series
- Deep Learning VM images: https://cloud.google.com/deep-learning-vm/docs/images

## Repo layout

```
vllm-on-gcp/
├── README.md               # quick run: only the commands
├── step-by-step.md         # this guide: every step explained
├── .claude/skills/vllm-on-gcp/  # Claude Code skill: guided run of the quick start
├── .claude/skills/vllm-on-local/  # Claude Code skill: guided run on your Mac (Colima, CPU)
├── scripts/
│   ├── 00_config.sh        # your settings
│   ├── 01_create_vm.sh     # laptop: create the GPU VM
│   ├── 02_install_vllm.sh  # VM: install uv + vLLM
│   ├── 03_start_server.sh  # VM: start the OpenAI-compatible server
│   ├── 04_test.sh          # laptop: test the API
│   ├── 99_cleanup.sh       # laptop: delete the VM
│   ├── copy_to_vm.sh       # laptop: copy this repo to the VM
│   ├── start_server_bg.sh  # VM: start the server in tmux and wait until ready
│   ├── set_hf_token.sh     # laptop: send a Hugging Face token to the VM (gated models only)
│   └── tunnel.sh           # laptop: SSH tunnel only, for the demo
├── local/                  # run on your Mac instead of Google Cloud (Ubuntu VM in Colima, CPU only)
│   ├── config.sh           # settings: VM size, model, port
│   ├── 01_start_vm.sh      # Mac: create and start the VM
│   ├── 02_install_vllm.sh  # Mac: install the CPU build of vLLM in the VM
│   ├── set_hf_token.sh     # Mac: save a Hugging Face token in the VM (gated models only)
│   ├── 03_start_server.sh  # Mac: start the server in the VM and wait until ready
│   ├── logs.sh             # Mac: show the server log
│   ├── 99_cleanup.sh       # Mac: stop the VM (--delete removes it)
│   └── vm_install.sh, vm_serve.sh   # run inside the VM by the scripts above
├── demo/
│   ├── preflight.sh        # laptop: check everything before the talk
│   ├── demo.sh             # laptop: guided demo, one step per Enter
│   └── watch_metrics.sh    # laptop: live running / waiting / KV cache
├── examples/
│   ├── chat_client.py      # OpenAI Python client, streaming
│   └── load_test.py        # many users at once
└── requirements.txt        # laptop: openai package
```
