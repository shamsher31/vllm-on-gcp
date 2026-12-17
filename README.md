# Run vLLM on Google Cloud (quick run)

Run [vLLM](https://docs.vllm.ai) on a Google Cloud GPU and call it like the OpenAI API, using the scripts in this repo.

It goes with the talk **"Inside vLLM: Serving LLMs Fast and Cheap"** (Google Pune, December 2026).

```
Your laptop  --SSH tunnel (port 8000)-->  GCP VM: g2-standard-8, 1x NVIDIA L4 (24 GB)
                                           └── vllm serve google/gemma-3-1b-it
                                               (OpenAI-compatible API on localhost:8000)
```

This page is the short version: only the commands. It takes about 20 minutes and costs roughly a dollar or two of L4 time if you delete the VM at the end.

**Want the details?** [step-by-step.md](step-by-step.md) explains every step, the server flags, the load tests, other models and troubleshooting.

## Before you start

You need:

1. A Google Cloud project with **billing turned on**.
2. The **gcloud CLI**, logged in (`gcloud auth login`), or Cloud Shell.
3. **GPU quota** for at least 1 NVIDIA L4 in your region. New projects often have 0.
4. A free **Hugging Face token** (`hf_...`) from an account that has accepted the [Gemma 3 1B](https://huggingface.co/google/gemma-3-1b-it) licence.

How to get each of these: [step-by-step.md, "Before you start"](step-by-step.md#before-you-start).

## Let Claude run it for you

If you use [Claude Code](https://claude.com/claude-code), this repo includes a skill that does the steps below for you. It asks which Google Cloud project and zone to use, shows you how to send your Hugging Face token to the VM without pasting it into the chat, and deletes the VM at the end.

```bash
git clone https://github.com/shamsher31/vllm-on-gcp.git && cd vllm-on-gcp && claude
```

Then type `/vllm-on-gcp`, or just say "run the quick start".

Prefer to do it by hand? Follow the steps below.

## No Google Cloud account? Run it on your Mac

You can try the same server for free on an Apple silicon Mac. It runs inside an Ubuntu VM managed by [Colima](https://github.com/abiosoft/colima) (`brew install colima`). There is no GPU in that VM, so vLLM runs on CPU: fine for learning the API and the metrics, much slower than the L4 numbers from the talk.

With Claude Code, type `/vllm-on-local`. By hand:

```bash
bash local/01_start_vm.sh        # create and start the Ubuntu VM (6 CPUs, 8 GB RAM)
bash local/02_install_vllm.sh    # install the CPU build of vLLM in the VM
bash local/03_start_server.sh    # start the server, wait for "Ready"
source local/config.sh           # point the test and demo scripts at the local model
bash scripts/04_test.sh          # ask it a question
```

The local run uses a small open model, `LiquidAI/LFM2.5-VL-450M`, so you do not need a Hugging Face account. The API is at `http://localhost:8000/v1` with no tunnel, and after `source local/config.sh` the scripts in `demo/` and `examples/` work against it too. When you are done, `bash local/99_cleanup.sh` stops the VM, and `bash local/99_cleanup.sh --delete` removes it.

## On your laptop

1. Clone the repo:

   ```bash
   git clone https://github.com/shamsher31/vllm-on-gcp.git && cd vllm-on-gcp
   ```

2. Set your project (and zone, if not `us-central1-a`), then create the VM:

   ```bash
   export PROJECT_ID=my-project
   export ZONE=us-central1-a
   bash scripts/01_create_vm.sh
   ```

3. Wait 2–3 minutes for the NVIDIA driver, then SSH in:

   ```bash
   gcloud compute ssh vllm-demo --zone=$ZONE
   ```

## On the VM

4. Clone the repo and install vLLM:

   ```bash
   git clone https://github.com/shamsher31/vllm-on-gcp.git && cd vllm-on-gcp
   bash scripts/02_install_vllm.sh
   ```

5. Set your Hugging Face token, then start the server in the background. The script waits until the server is healthy and prints "Ready":

   ```bash
   export HF_TOKEN=hf_xxx
   bash scripts/start_server_bg.sh
   ```

## Back on your laptop (two terminals)

6. Terminal 1: open the tunnel and leave it running:

   ```bash
   bash scripts/tunnel.sh
   ```

7. Terminal 2: install the client package and run the preflight check:

   ```bash
   pip install -r requirements.txt
   bash demo/preflight.sh
   ```

   The preflight checks the tunnel, the loaded model, a real chat request and the metrics endpoint. "All 7 checks passed" means the whole chain works.

8. For the complete walkthrough, including the load tests:

   ```bash
   bash demo/demo.sh
   ```

## Clean up

9. Delete the VM so the GPU stops billing:

   ```bash
   bash scripts/99_cleanup.sh
   ```

## If something fails

| Where | Likely cause | Fix |
|---|---|---|
| VM creation | No L4 quota or no stock in the zone | Try another zone from the list in [step-by-step.md](step-by-step.md), Step 1 |
| VM creation | Image family `common-cu129-ubuntu-2404-nvidia-580` was retired | List current families with the command in `scripts/00_config.sh` |
| Model download (`401` / `403`) | Gemma licence not accepted, or `HF_TOKEN` not set in that terminal | Accept the licence on Hugging Face and export the token again |
| Preflight: cannot reach `/health` | Tunnel is closed or the server stopped | Restart `bash scripts/tunnel.sh`; on the VM check `tail -n 50 ~/vllm.log` |
