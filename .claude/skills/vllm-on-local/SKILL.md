---
name: vllm-on-local
description: Guided run of vLLM on the user's own Mac, with no cloud account and no cost: starts an Ubuntu VM with Colima, installs the CPU build of vLLM in it, gets their Hugging Face token into the VM safely, starts the server, tests the API on localhost and stops or deletes the VM at the end. Use this whenever the user wants to run, try, set up, test, resume or clean up vLLM locally, on their laptop or Mac, in Colima, without a GPU or without Google Cloud, or says things like "run it locally", "I don't have a GCP account" or "stop the local VM", even if they do not name the skill. For the Google Cloud GPU run, use vllm-on-gcp instead.
---

# vLLM on your Mac: guided local run

Walk the user through running vLLM inside an Ubuntu VM on their own Mac, using the scripts in `local/`. Run the scripts for them and ask only for the decisions that are theirs. The audience is people who attended a talk on vLLM; many have never used Colima, so explain each step in one plain sentence before you run it and say what you saw after.

This is the no-cost twin of the Google Cloud run (`vllm-on-gcp` skill). Same model, same port, same API, so `demo/`, `examples/` and `scripts/04_test.sh` work unchanged. The difference that matters: **there is no GPU here.** A Linux VM on a Mac cannot use the Mac's GPU, so vLLM runs on CPU. It is good for learning the API and seeing the metrics, and slow compared with the L4 numbers from the talk. Say this once, early, so nobody is surprised by the speed.

The scripts in `local/` are the source of truth. Run them instead of retyping their contents. Settings live in `local/config.sh` and can be overridden from the environment (`VM_MEMORY=12 bash local/01_start_vm.sh`).

## Ground rules

- **The Hugging Face token is a secret.** Do not ask the user to paste it into the chat, and do not read, echo or log it. The user saves it in the VM themselves with `local/set_hf_token.sh` (Step 3). If they paste it into the chat anyway, do not use it; tell them to revoke it on Hugging Face, create a new one, and use the script.
- **Leave their other Colima and Docker setup alone.** Everything here uses its own Colima profile, `vllm-local`. Never stop, delete or reconfigure another profile, and never run a bare `colima stop` or `colima delete` (those act on the user's default profile).
- **Ask before deleting.** Stopping the VM is harmless and you can just do it when the user is finished. Deleting it removes the vLLM install and the downloaded model, so get a clear yes first.
- **Resume, don't restart.** Step 1 finds out what already exists; skip the steps that are already done.

## Step 1 – Check the Mac and what already exists

Run these together and report a short summary:

- `uname -m` — this run is for Apple silicon (`arm64`). On an Intel Mac, stop and explain: the CPU build of vLLM needs CPU features (AVX-512) that Intel Macs do not have; point them to the Google Cloud run.
- `colima version` — if missing, ask before installing it with `brew install colima` (if `brew` is missing too, point them to https://brew.sh and stop).
- `colima list` — shows whether the `vllm-local` profile exists and is running, and what else is running.
- Memory: `sysctl -n hw.memsize`. The VM takes 8 GB by default. If the Mac has 16 GB or less, or other Colima VMs are running, say so and suggest closing heavy apps; with 8 GB of RAM in total this run is not practical.
- `curl -sf http://localhost:8000/health` — if this answers, a server is already up; go to Step 5. If something else is using port 8000, pass `PORT=<other>` to every command below.

## Step 2 – Start the VM and install vLLM

```bash
bash local/01_start_vm.sh
```

This creates an Ubuntu VM (6 CPUs, 8 GB RAM, 40 GB disk) the first time, and just starts it after that. It ends with a line like `VM is up: Ubuntu 24.04 ..., aarch64`.

```bash
bash local/02_install_vllm.sh
```

This installs the CPU build of vLLM inside the VM. It takes a few minutes; run it with a long timeout or in the background. It is done when it prints `vLLM version:`. Skip it if `colima ssh --profile vllm-local -- test -x vllm-env/bin/vllm` succeeds.

## Step 3 – Hugging Face token (the user does this part)

The model, Gemma 3 1B, is gated. Check both with the user:

1. They have accepted the licence at https://huggingface.co/google/gemma-3-1b-it (approved right away).
2. They have a **Read** token from https://huggingface.co/settings/tokens.

Then ask them to open **their own terminal** in this repo folder and run:

```bash
bash local/set_hf_token.sh
```

It asks for the token with hidden input and saves it inside the VM, so the token never appears in this chat. Wait until they say it printed "Token saved in the VM". You can confirm without seeing the value:

```bash
colima ssh --profile vllm-local -- sh -c 'test -s ~/.cache/huggingface/token && echo token-present'
```

If the user does not want a Hugging Face account at all, offer an open model instead and pass it to every later command, for example `MODEL=Qwen/Qwen2.5-0.5B-Instruct`. Then no token is needed.

## Step 4 – Start the server

```bash
bash local/03_start_server.sh
```

This starts vLLM in a tmux session inside the VM and waits until it prints `Ready`. The first start downloads the model (about 2 GB) and loading on CPU takes a few minutes, so run it with a long timeout or in the background. If it says the server exited, it prints the end of the log; `bash local/logs.sh` shows it again.

- A `401`, `403` or "gated repo" error means the licence was not accepted or the token is wrong: go back to Step 3.
- A process that is "Killed", or the VM freezing, means it ran out of memory: stop, then start the VM again with more (`VM_MEMORY=12`). Memory size only changes after `bash local/99_cleanup.sh` followed by `colima start --profile vllm-local --memory 12`.

## Step 5 – Test from the Mac

Colima forwards the VM's port to the Mac, so there is no tunnel step. The API is at `http://localhost:8000/v1`.

1. Set up Python for the examples (once): `python3 -m venv .venv && .venv/bin/pip install -q -r requirements.txt`

2. Run the preflight with the venv first on the path:

   ```bash
   PATH="$PWD/.venv/bin:$PATH" bash demo/preflight.sh
   ```

   "All 7 checks passed" means the whole chain works. Its fix hints mention the SSH tunnel and "the VM" because it was written for the Google Cloud run; here the equivalent fixes are `bash local/03_start_server.sh` and `bash local/logs.sh`.

3. Show it working, and keep the load small because this is a CPU:

   ```bash
   bash scripts/04_test.sh
   .venv/bin/python examples/load_test.py --users 1
   .venv/bin/python examples/load_test.py --users 4
   ```

   Point out what carries over from the talk: total tokens/s still rises when requests run together (continuous batching), even on CPU. Do not compare the absolute numbers with the GPU run; they are many times lower.

If the user passed a different `MODEL` or `PORT` when starting the server, pass the same values to these commands.

Then tell the user what they can try in their own terminal: `bash demo/demo.sh` (the guided demo; it waits for Enter at each step, so it does not work when run by you) and `bash demo/watch_metrics.sh` for live metrics.

## Step 6 – Stop or delete

When the user is finished, stop the VM so it gives the memory back to the Mac:

```bash
bash local/99_cleanup.sh
```

Everything is kept, and the next run is just Step 2's first command and Step 4. To remove the VM completely (vLLM install, downloaded model and saved token included), ask first, then:

```bash
bash local/99_cleanup.sh --delete
```

Confirm with `colima list` and tell the user what state it is in. Do not end the session with the VM running without saying so: it costs no money, but it holds 8 GB of the Mac's memory.

## If the user only wants one part

- "Is it still running?" → `colima list` and `curl -sf http://localhost:8000/health`.
- "The server stopped" → `bash local/logs.sh`, then Step 4.
- "Try another model" → pass `MODEL=<name>` to Step 4 and Step 5. Stay at about 1B parameters or smaller; larger models are very slow on CPU and may not fit in memory.
- "I want the real GPU numbers" → that is the Google Cloud run: the `vllm-on-gcp` skill and `README.md`.
