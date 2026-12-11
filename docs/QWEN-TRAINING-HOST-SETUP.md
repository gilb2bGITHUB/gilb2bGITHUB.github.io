# Qwen Training Host Setup (real GPU)

NRL-2026-0902-QWEN-TRAINING-LANE

The Ai Swami sandbox has **no GPU and no trainer runtime**, and OpenRouter is
inference-only (it does not fine-tune). Real training therefore runs on a host
you control. Everything below is real, verifiable work — nothing simulated.

## 1. Provision the host

Any of these works:

| Option | Notes |
| --- | --- |
| Local workstation with an NVIDIA GPU | ≥24 GB VRAM recommended for 7B LoRA; 8–12 GB is enough for 0.5B–1.5B Qwen |
| Cloud GPU VM (RunPod / Lambda / Vast / GCP A100 / AWS g5) | Cheapest path for one-off jobs |
| On-prem server | Needs outbound HTTPS to the Ai Swami cloud functions |

Requirement: NVIDIA driver + CUDA, Python 3.10+, outbound HTTPS.

## 2. Install the runtime

```bash
git clone <your app repo> && cd host-sidecar-python
python -m venv .venv && source .venv/bin/activate
pip install torch --index-url https://download.pytorch.org/whl/cu124
pip install -r requirements-training.txt
```

## 3. Wire the worker token

The lane authenticates the worker with the cloud secret
`QWEN_TRAINING_WORKER_TOKEN`. Secrets are write-only in the cloud store, so the
value cannot be read back — set it to a value you also hold, then export the
same value on the host:

```bash
export SUPABASE_FUNCTIONS_URL="https://<project-ref>.supabase.co/functions/v1"
export SUPABASE_ANON_KEY="<publishable anon key>"
export QWEN_TRAINING_WORKER_TOKEN="<same value as the cloud secret>"
export QWEN_TRAINER_CMD="python qwen_lora_trainer.py"
export QWEN_BASE_MODEL_LOCAL="Qwen/Qwen2.5-1.5B-Instruct"   # informational
```

## 4. Preflight

```bash
python qwen_training_doctor.py
```

It checks env vars, `nvidia-smi`, torch CUDA, transformers/datasets/peft/accelerate,
and performs a live `claim` against the lane to prove the worker token is accepted.
Every `FAIL` line is blocking; fix them before submitting a job.

## 5. Dataset format (JSONL, one object per line)

Any of these row shapes is accepted:

```jsonl
{"messages":[{"role":"user","content":"..."},{"role":"assistant","content":"..."}]}
{"prompt":"...","completion":"..."}
{"text":"..."}
```

## 6. Run a job end to end

1. Start the worker on the host: `python qwen_training_worker.py`
2. In the app: **Master Admin → Qwen Model-Training Lane** → upload the JSONL
   dataset → submit a job (base model, epochs, LR, batch size).
3. The worker claims the job, receives a short-lived signed download URL for the
   private dataset, launches `qwen_lora_trainer.py`, and streams
   `step=n/total loss=…` back — the panel shows live progress.
4. On success the trainer prints `trained_model=<base>::lora::<job-id>`; the lane
   marks the job `succeeded` and writes the trained-model registry entry, which
   then surfaces in **Quantum Cloud** and the **Core Logic** memory imprint.

## Failure semantics (by design)

- No GPU → trainer exits non-zero, job is marked **failed** with the reason. It
  never fabricates a `trained_model=` line.
- No worker running → job stays **queued**. That is correct, not a bug.
- Bad worker token → `401 worker_token_invalid`, surfaced by the doctor.
- `QWEN_ALLOW_CPU=1` permits a tiny CPU smoke run; it is labeled smoke mode and
  is not production training.

---

## Step-by-step: torch → CUDA → trainer → doctor loop

Run these in order on the GPU host. Do not skip ahead: each step is a gate.

1. **Verify the GPU is visible to the OS**
   ```bash
   nvidia-smi
   ```
   Expect a table with your GPU and a CUDA version. If this fails, install the
   NVIDIA driver first (`sudo apt install -y nvidia-driver-550` on Ubuntu, or the
   vendor installer on Windows) and reboot.

2. **Create the environment**
   ```bash
   cd host-sidecar-python
   python -m venv .venv
   source .venv/bin/activate          # Windows: .venv\Scripts\activate
   python -m pip install -U pip wheel
   ```

3. **Install torch built for your CUDA line**
   ```bash
   # CUDA 12.4 wheels (match the major line reported by nvidia-smi)
   pip install torch --index-url https://download.pytorch.org/whl/cu124
   python -c "import torch;print(torch.__version__, torch.cuda.is_available(), torch.cuda.get_device_name(0))"
   ```
   The second command must print `True` and your GPU name. `False` means the
   wheel does not match the driver — reinstall with the correct `cuXXX` index.

4. **Install the trainer stack**
   ```bash
   pip install -r requirements-training.txt
   ```
   This brings in transformers, datasets, peft, accelerate, and bitsandbytes.

5. **Export the lane credentials** (same values as steps 3 above)
   ```bash
   export SUPABASE_FUNCTIONS_URL="https://<project-ref>.supabase.co/functions/v1"
   export SUPABASE_ANON_KEY="<publishable anon key>"
   export QWEN_TRAINING_WORKER_TOKEN="<same value as the cloud secret>"
   export QWEN_TRAINER_CMD="python qwen_lora_trainer.py"
   ```
   The cloud secret is write-only: if you no longer hold the value, generate a
   new one in the app's secret store and export the new value here.

6. **Run the doctor and repeat until every line passes**
   ```bash
   python qwen_training_doctor.py; echo "exit=$?"
   ```
   Fix the first `FAIL` line, then run it again. Typical fixes:

   | FAIL line | Fix |
   | --- | --- |
   | `env QWEN_TRAINING_WORKER_TOKEN` | export it in this shell (step 5) |
   | `nvidia-smi not found` | driver not installed / not on PATH (step 1) |
   | `torch.cuda.is_available() == False` | wrong torch wheel (step 3) |
   | `transformers/peft/accelerate missing` | rerun step 4 inside the venv |
   | `claim rejected 401` | host token ≠ cloud secret; re-set both |
   | `claim rejected 404` | wrong `SUPABASE_FUNCTIONS_URL` |

   Loop it automatically if you prefer:
   ```bash
   until python qwen_training_doctor.py; do echo "--- fix the FAIL above, retrying in 20s"; sleep 20; done
   ```

7. **Start the worker**
   ```bash
   python qwen_training_worker.py
   ```
   Leave it running. It claims queued jobs, streams progress, and writes the
   trained-model record back to the lane.

8. **Submit from the app**
   In Master Admin → *Qwen Model-Training Lane*: press **Generate real JSONL
   dataset** (or upload your own), pick a base model, then **Submit job**. The
   job moves `queued → claimed → running → succeeded`. On success the trained
   model is folded into the trained-model registry and appears in Quantum Cloud
   plus Core Logic memory.

Until step 7 is running on a real GPU host, submitted jobs stay `queued` — the
panel says so explicitly rather than implying progress.
