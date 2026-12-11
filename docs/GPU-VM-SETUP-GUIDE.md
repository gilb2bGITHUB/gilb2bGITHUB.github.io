# GPU VM Setup Guide — CUDA · PyTorch · Qwen Trainer · Worker Token

NRL-2026-0903-GPUVM-VCHIP · companion to `QWEN-TRAINING-HOST-SETUP.md`

Everything below runs on **your** machine (cloud GPU VM or local box with an
NVIDIA card). The Ai Swami sandbox has no GPU and no hypervisor, so it cannot
provision or run this for you — these are the exact commands to run yourself.

---

## 0. What you need before starting

| Requirement | Check |
| --- | --- |
| NVIDIA GPU + driver | `nvidia-smi` prints a table |
| Ubuntu 22.04 / 24.04 (or WSL2) | `lsb_release -a` |
| Python 3.10–3.12 | `python3 --version` |
| Outbound HTTPS | `curl -sI https://tazsrezjjxfvhklourqy.supabase.co/functions/v1/ \| head -1` |
| The value you set for the cloud secret `QWEN_TRAINING_WORKER_TOKEN` | you hold it; the cloud store is write-only |

---

## 1. Provision the VM (example: any CUDA-capable cloud GPU)

Pick an image that already ships the NVIDIA driver (RunPod "PyTorch 2.x CUDA
12.4", Lambda GPU Cloud, GCP Deep Learning VM, AWS `g5` with the NVIDIA AMI).
Size guidance:

| Base model | Minimum VRAM (LoRA, bf16) |
| --- | --- |
| Qwen2.5-0.5B-Instruct | 8 GB |
| Qwen2.5-1.5B-Instruct | 12 GB |
| Qwen2.5-7B-Instruct | 24 GB |

Verify the driver first — nothing else matters until this works:

```bash
nvidia-smi
```

If it is missing on Ubuntu:

```bash
sudo apt-get update
sudo apt-get install -y nvidia-driver-550
sudo reboot
```

---

## 2. System packages and Python venv

```bash
sudo apt-get update
sudo apt-get install -y python3-venv python3-pip git build-essential

git clone <your app repo> aiswami && cd aiswami/host-sidecar-python
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip wheel
```

---

## 3. CUDA-enabled PyTorch

The CUDA runtime ships inside the wheel — you do NOT need a separate CUDA
toolkit install for training.

```bash
pip install torch --index-url https://download.pytorch.org/whl/cu124
python -c "import torch; print(torch.__version__, torch.cuda.is_available(), torch.cuda.get_device_name(0))"
```

Expected output shape: `2.6.0+cu124 True NVIDIA A100-SXM4-80GB`.
If it prints `False`, the driver is older than the wheel's CUDA — either install
a newer driver or use the `cu121` index URL instead.

---

## 4. Trainer dependencies

```bash
pip install -r requirements-training.txt
python -c "import transformers, peft, datasets, accelerate; print('trainer deps ok')"
```

---

## 5. Environment exports (the four variables)

```bash
export SUPABASE_FUNCTIONS_URL="https://tazsrezjjxfvhklourqy.supabase.co/functions/v1"
export SUPABASE_ANON_KEY="<the app publishable/anon key>"
export QWEN_TRAINING_WORKER_TOKEN="<exact value you set as the cloud secret>"
export QWEN_TRAINER_CMD="python qwen_lora_trainer.py"
```

Persist them for future shells:

```bash
cat >> ~/.bashrc <<'EOF'
export SUPABASE_FUNCTIONS_URL="https://tazsrezjjxfvhklourqy.supabase.co/functions/v1"
export SUPABASE_ANON_KEY="<the app publishable/anon key>"
export QWEN_TRAINING_WORKER_TOKEN="<exact value you set as the cloud secret>"
export QWEN_TRAINER_CMD="python qwen_lora_trainer.py"
EOF
source ~/.bashrc
```

### Setting the cloud side of the token

The worker token is a shared secret with exactly one rule: **the value exported
on the host must byte-match the cloud secret `QWEN_TRAINING_WORKER_TOKEN`.**

1. Generate a strong value on the host and keep it:
   ```bash
   openssl rand -hex 32
   ```
2. Ask Ai Swami (in chat) to set the cloud secret `QWEN_TRAINING_WORKER_TOKEN`
   to that value — a secure form opens; paste it there. Nothing is echoed back,
   and the sandbox never sees it in plain text.
3. Export the same value on the host as shown above.

A mismatch shows up as HTTP `401` on `claim` — that is the token check working,
not a bug.

---

## 6. Preflight doctor — run until exit code 0

```bash
python qwen_training_doctor.py; echo "exit=$?"
```

Every `FAIL` line is blocking. Typical fixes:

| FAIL | Fix |
| --- | --- |
| `nvidia-smi not found` | install the driver (step 1) |
| `torch.cuda.is_available() == False` | driver/wheel CUDA mismatch (step 3) |
| `lane claim -> 401` | token mismatch (step 5) |
| `missing env SUPABASE_ANON_KEY` | re-export (step 5) |

Do not skip the doctor: the worker refuses to start while it fails.

---

## 7. Start the worker

```bash
python qwen_training_worker.py
```

It polls `claim`, downloads the dataset with a signed URL, runs
`QWEN_TRAINER_CMD`, streams progress, then calls `complete` with the final loss
and model id. Keep it running under `tmux`/`systemd` for long jobs:

```bash
tmux new -s qwen 'source .venv/bin/activate && python qwen_training_worker.py'
```

---

## 8. Submit a job from Master Admin

1. Open **Master Admin → Qwen Model-Training Lane**.
2. Build or upload a dataset (the "Build from Ai Swami references" button
   produces real JSONL from Fire Silo / Prime Directive documents plus any text,
   image, or video you add).
3. Pick a base model, set epochs/LR/rank, press **Submit job**.
4. The row moves `queued → running → succeeded` as the worker reports in. With
   no worker running it stays `queued` — that is honest queue state, not a
   failure.

---

## 9. Load the finished model into Quantum Cloud

When the job reports `succeeded`, the model is imprinted into the trained-model
registry and Core Logic, and appears under **Quantum Cloud → Qwen Relay Lane →
Trained models**.

Press **Deploy** on the row to create a chat endpoint. The route is resolved
honestly:

- **`ollama-local`** — a matching tag exists on your reachable Ollama host, so
  the endpoint really executes your fine-tuned weights.
- **`openrouter-base`** — no local tag; the endpoint executes the recorded base
  model through the relay and is labelled as base-weight inference. OpenRouter
  does not serve private fine-tuned weights.

To get the `ollama-local` route, convert the LoRA output and register it locally:

```bash
# merge the adapter into the base weights, then build a GGUF for Ollama
python -m peft.utils.merge_adapter --help   # see qwen_lora_trainer.py --merge-out
cat > Modelfile <<'EOF'
FROM ./qwen-merged.gguf
PARAMETER temperature 0.6
EOF
ollama create qwen-swami-lora:v1 -f Modelfile
ollama list      # confirm the tag exists
```

Then expose the host to the app (ngrok/cloudflared) and set `OLLAMA_URL` in
Master Admin → Ollama MCP Settings. Press **Redeploy** in Quantum Cloud; the
route flips to `ollama-local`.

---

## 10. Short job on an Ollama-only host (no fine-tuning)

Ollama serves inference; it does not fine-tune. On an Ollama-only box the
supported "short job" is a **small LoRA run with the local base weights** using
the trainer above — Ollama is then only the serving layer (step 9). If the box
has no NVIDIA GPU, the trainer will not run: there is no CPU fallback that would
finish in reasonable time, and none is pretended here.

---

## 11. GPU ⇄ MX GraphX VChip advisory link

Once the host is real, register it so the VChip lane can reason about it:

```js
// browser console, Master Admin session
window.__gpuVmVchipBridge.declareHost({
  label: "runpod-a100",
  gpuName: "NVIDIA A100-SXM4-80GB",
  vramGb: 80,
  cudaVersion: "12.4",
  torchVersion: "2.6.0+cu124",
  functionsUrl: "https://tazsrezjjxfvhklourqy.supabase.co/functions/v1",
});
window.__gpuVmVchipBridge.recordProbe(true, "doctor exit=0");
await window.__gpuVmVchipBridge.advise("compute-speed");
```

Until `recordProbe(true)` runs, the bridge reports `unverified` and pins the
proposed speed factor to `1.00×` — it never claims acceleration it cannot prove.
