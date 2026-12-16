# Quick run: test it end to end

A full run on a fresh GPU VM, starting from the public repo. It takes about 20 minutes and costs roughly a dollar or two of L4 time if you delete the VM at the end.

For the explanation behind each step, see [README.md](README.md).

## On your laptop

1. Clone the repo into a fresh folder, so you test what others will get:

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
| VM creation | No L4 quota or no stock in the zone | Try another zone from the list in README Step 1 |
| VM creation | Image family `common-cu129-ubuntu-2404-nvidia-580` was retired | List current families with the command in `scripts/00_config.sh` |
| Model download (`401` / `403`) | Gemma licence not accepted, or `HF_TOKEN` not set in that terminal | Accept the licence on Hugging Face and export the token again |
| Preflight: cannot reach `/health` | Tunnel is closed or the server stopped | Restart `bash scripts/tunnel.sh`; on the VM check `tail -n 50 ~/vllm.log` |
