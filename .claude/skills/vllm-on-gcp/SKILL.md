---
name: vllm-on-gcp
description: Guided run of this repo's vLLM-on-Google-Cloud quick start. Asks the user which gcloud project and zone to use, creates the L4 GPU VM, installs vLLM, starts the server with a small open model (no Hugging Face token needed), opens the SSH tunnel, tests the API and deletes the VM at the end. Use this whenever the user wants to run, try, set up, test, resume or clean up the vLLM demo from this repo, or says things like "run the quick start", "set this up for me", "deploy vLLM on GCP" or "delete the demo VM", even if they do not name the skill.
---

# vLLM on Google Cloud: guided run

Walk the user through the quick run in `README.md`, running the repo's scripts for them and asking only for the decisions that are theirs to make. The audience is people who attended a talk on vLLM: many are new to Google Cloud, so explain each step in one plain sentence before you run it and say what you saw after.

The scripts in `scripts/` and `demo/` are the source of truth. Run them instead of retyping their contents, so the user ends up having done exactly what the README describes. `step-by-step.md` has the long explanations and a troubleshooting table; read it when something fails or the user asks "why".

## Ground rules

- **Money.** The VM bills for the GPU while it exists. Say so before creating it, get a clear yes, and never end the session without either deleting the VM or telling the user plainly that it is still running and how to delete it.
- **A Hugging Face token is a secret.** The default model needs none. If the user chooses a gated model (Step 5), do not ask them to paste the token into the chat, and do not read, echo or log it. The user sends it to the VM themselves with `scripts/set_hf_token.sh`. If they paste it into the chat anyway, do not use it; tell them to revoke it on Hugging Face, create a new one, and use the script.
- **Ask, don't guess, for:** which project, which zone (when the default has no quota), the go-ahead to create the VM, and the go-ahead to delete it. Use the question tool if you have one, so the user can pick from a list. Everything else, just do.
- **Resume, don't restart.** A user may come back mid-way. Step 1 finds out what already exists; skip the steps that are already done.

## Settings used in every command

Every script reads `scripts/00_config.sh`, which takes `PROJECT_ID` and `ZONE` from the environment. Shell state does not carry between your commands, so prefix each one:

```bash
PROJECT_ID=<project> ZONE=<zone> bash scripts/<script>.sh
```

The VM is named `vllm-demo` and the API port is `8000` unless the user changed `00_config.sh`.

## Step 1 – Check the laptop and what already exists

Run these checks together and report a short summary:

- `gcloud --version` — if missing, point the user to https://cloud.google.com/sdk/docs/install and stop.
- `gcloud auth list` — if no active account, ask the user to run `gcloud auth login` in their own terminal (it opens a browser) and tell you when done.
- `python3 --version`, `curl --version`.
- Once a project is known: `gcloud compute instances list --project <project> --filter="name=vllm-demo"` to see if the VM already exists and whether it is running.

## Step 2 – Choose the project and zone

1. Run `gcloud projects list --format="table(projectId,name)"` and ask the user which project to use. If there is only one, confirm it rather than assuming.
2. Check billing: `gcloud billing projects describe <project> --format="value(billingEnabled)"`. If it is not `True`, the VM cannot be created; send the user to https://console.cloud.google.com/billing and wait.
3. Pick the zone. Default is `us-central1-a`; from India an `asia-south1` zone has lower latency. Two quotas must both be at least 1, so check both before offering a zone. The regional L4 quota (prints metric, limit, usage):

   ```bash
   gcloud compute regions describe <region> --project <project> --flatten="quotas[]" --format="value(quotas.metric,quotas.limit,quotas.usage)" | grep "^NVIDIA_L4_GPUS"
   ```

   And the project-wide GPU quota, which is 0 on most new projects even when the regional one is 1:

   ```bash
   gcloud compute project-info describe --project <project> --flatten="quotas[]" --format="value(quotas.metric,quotas.limit,quotas.usage)" | grep "^GPUS_ALL_REGIONS"
   ```

   If the Compute Engine API is not enabled yet these commands fail; enable it with `gcloud services enable compute.googleapis.com --project <project>` and retry. If either limit is 0, do not try to create the VM. Tell the user they need to request quota (IAM & Admin → Quotas, search `GPUs (all regions)` or `NVIDIA L4 GPUs`, ask for 1; see "Before you start" in `step-by-step.md`) and that approval can take minutes to a day. For a regional limit of 0, offer to check another region first.

## Step 3 – Create the VM

Tell the user: this creates a `g2-standard-8` VM with one NVIDIA L4 GPU, it bills until deleted (link: https://cloud.google.com/compute/gpus-pricing), and the script also sets this project as their gcloud default. Ask for a yes, then:

```bash
PROJECT_ID=<project> ZONE=<zone> bash scripts/01_create_vm.sh
```

If it fails with a stock or quota error (`ZONE_RESOURCE_POOL_EXHAUSTED`, `QUOTA_EXCEEDED`), offer another zone. If the image family is not found, list current ones with the command in `scripts/00_config.sh` and pass `IMAGE_FAMILY=<family>` as well.

Then wait for the GPU driver. Poll every 30 seconds for up to 5 minutes until this prints an L4:

```bash
gcloud compute ssh vllm-demo --project <project> --zone <zone> --quiet --command "nvidia-smi --query-gpu=name,memory.total --format=csv,noheader"
```

`--quiet` lets gcloud create an SSH key without stopping to ask for a passphrase the first time.

## Step 4 – Install vLLM on the VM

```bash
gcloud compute ssh vllm-demo --project <project> --zone <zone> --quiet --command "git clone https://github.com/shamsher31/vllm-on-gcp.git 2>/dev/null; cd vllm-on-gcp && git pull -q && bash scripts/02_install_vllm.sh"
```

This takes a few minutes; run it with a long timeout or in the background. It is done when it prints `vLLM version:`.

## Step 5 – Only for a gated model: Hugging Face token

Skip this step for the default model, `LiquidAI/LFM2.5-VL-450M`. It is open and downloads without a Hugging Face account.

It applies only if the user asks for a gated model such as Gemma (`MODEL=google/gemma-3-1b-it`) or Llama. Then check both with them:

1. They have accepted the licence on the model's page, for Gemma https://huggingface.co/google/gemma-3-1b-it (approved right away).
2. They have a **Read** token from https://huggingface.co/settings/tokens.

Ask them to open **their own terminal** in this repo folder and run the command below. It asks for the token with hidden input and sends it straight to the VM over SSH, so the token never appears in this chat or on the laptop's disk:

```bash
PROJECT_ID=<project> ZONE=<zone> bash scripts/set_hf_token.sh
```

Give them the command with the real project and zone filled in. Wait until they say it printed "Token saved on the VM". You can confirm without seeing the value:

```bash
gcloud compute ssh vllm-demo --project <project> --zone <zone> --quiet --command "test -s ~/.cache/huggingface/token && echo token-present"
```

## Step 6 – Start the server

```bash
gcloud compute ssh vllm-demo --project <project> --zone <zone> --quiet --command "cd vllm-on-gcp && bash scripts/start_server_bg.sh"
```

This starts vLLM in a tmux session on the VM and waits (up to 15 minutes, usually 2–3) until it prints `Ready`. Run it in the background or with a long timeout. If it says the server exited, show the user the end of the log:

```bash
gcloud compute ssh vllm-demo --project <project> --zone <zone> --quiet --command "tail -n 40 ~/vllm.log"
```

A `401`, `403` or "gated repo" error means the model is gated and the licence was not accepted or the token is wrong: go to Step 5, then start again.

## Step 7 – Tunnel and test from the laptop

1. Start the tunnel as a background process and keep it running. It forwards `localhost:8000` to the VM, so no firewall port is opened:

   ```bash
   PROJECT_ID=<project> ZONE=<zone> bash scripts/tunnel.sh
   ```

2. Set up Python for the examples (once): `python3 -m venv .venv && .venv/bin/pip install -q -r requirements.txt`

3. Run the preflight with the venv first on the path:

   ```bash
   PATH="$PWD/.venv/bin:$PATH" bash demo/preflight.sh
   ```

   "All 7 checks passed" means the whole chain works. Each failed check prints its own fix.

4. Show it working. Run a chat request and the two load tests, and point out the result that matters: total tokens/s rises a lot with 32 users while per-user speed barely drops. That is continuous batching.

   ```bash
   bash scripts/04_test.sh
   .venv/bin/python examples/load_test.py --users 1
   .venv/bin/python examples/load_test.py --users 32
   ```

Then tell the user what they can try themselves in their own terminal: `bash demo/demo.sh` (the guided demo from the talk; it waits for Enter at each step, so it does not work when run by you) and `bash demo/watch_metrics.sh` for live metrics. The API is at `http://localhost:8000/v1` for as long as the tunnel is open.

## Step 8 – Clean up

When the user is finished, or before the session ends, ask whether to delete the VM. Be explicit that this removes the VM and its disk and cannot be undone, and that leaving it running keeps billing. On a yes, stop the tunnel process you started, then:

```bash
gcloud compute instances delete vllm-demo --project <project> --zone <zone> --quiet
```

Confirm with `gcloud compute instances list --project <project>` and tell the user the VM is gone. If they want to keep it, give them the delete command (`bash scripts/99_cleanup.sh`) and remind them it is still billing.

## If the user only wants one part

- "Is my VM still running?" / "delete the demo VM" → Step 1 to find it, then Step 8.
- "The server stopped" / "tunnel dropped" → check `tmux has-session -t vllm` on the VM, then Step 6 or 7.
- "Try a bigger model" → see "Try other models" in `step-by-step.md`; pass `MODEL=<name>` to both the start command on the VM and the laptop scripts.
