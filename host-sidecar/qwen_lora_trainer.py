#!/usr/bin/env python3
"""
Ai Swami · Qwen LoRA Trainer (operator host, real GPU required)
NRL-2026-0902-QWEN-TRAINING-LANE

This is the actual trainer runtime invoked by qwen_training_worker.py via
QWEN_TRAINER_CMD. It performs a genuine LoRA/PEFT supervised fine-tune of a
local Qwen checkpoint on a JSONL dataset, printing the exact protocol lines the
worker parses:

    step=<n>/<total> loss=<float>
    trained_model=<identifier>

Honest boundaries:
  * A CUDA (or ROCm) GPU is required. Without one this script exits non-zero and
    the job is marked FAILED — it never fakes weights or a success line.
  * OpenRouter is inference-only and is not used here at all.

Install on the training host (not in the Ai Swami sandbox):
    pip install -r requirements-training.txt

Env provided by the worker:
    QWEN_JOB_ID, QWEN_BASE_MODEL, QWEN_DATASET_PATH, QWEN_DATASET_URL,
    QWEN_EPOCHS, QWEN_LEARNING_RATE, QWEN_BATCH_SIZE
Optional:
    QWEN_OUTPUT_DIR   (default ./qwen-trained)
    QWEN_MAX_SEQ_LEN  (default 1024)
    QWEN_ALLOW_CPU=1  (explicit opt-in for a tiny CPU smoke run)
"""

from __future__ import annotations

import json
import os
import sys
import urllib.request
from pathlib import Path

MAX_SEQ_LEN = int(os.environ.get("QWEN_MAX_SEQ_LEN", "1024"))
OUTPUT_ROOT = Path(os.environ.get("QWEN_OUTPUT_DIR", "./qwen-trained"))


def fatal(message: str) -> "int":
    print(f"FATAL: {message}", file=sys.stderr, flush=True)
    return 3


def resolve_dataset() -> Path:
    url = os.environ.get("QWEN_DATASET_URL", "").strip()
    local = os.environ.get("QWEN_DATASET_PATH", "").strip()
    if local and Path(local).is_file():
        return Path(local)
    if not url:
        raise SystemExit(fatal("no dataset available (QWEN_DATASET_URL / QWEN_DATASET_PATH unset)"))
    dest = Path("./.qwen-dataset-cache") / (Path(local).name or "dataset.jsonl")
    dest.parent.mkdir(parents=True, exist_ok=True)
    print(f"downloading dataset → {dest}", flush=True)
    urllib.request.urlretrieve(url, dest)  # signed, short-lived URL from the lane
    return dest


def load_rows(path: Path) -> list[dict]:
    rows: list[dict] = []
    with path.open("r", encoding="utf-8") as handle:
        for raw in handle:
            raw = raw.strip()
            if not raw:
                continue
            rows.append(json.loads(raw))
    if not rows:
        raise SystemExit(fatal(f"dataset {path} contains no JSONL rows"))
    return rows


def to_text(row: dict) -> str:
    if "messages" in row and isinstance(row["messages"], list):
        return "\n".join(
            f"<|im_start|>{m.get('role','user')}\n{m.get('content','')}<|im_end|>"
            for m in row["messages"]
        )
    if "prompt" in row or "completion" in row:
        return f"<|im_start|>user\n{row.get('prompt','')}<|im_end|>\n<|im_start|>assistant\n{row.get('completion','')}<|im_end|>"
    if "text" in row:
        return str(row["text"])
    raise SystemExit(fatal("unsupported row shape; expected messages[] | prompt/completion | text"))


def main() -> int:
    job_id = os.environ.get("QWEN_JOB_ID", "unknown-job")
    base_model = os.environ.get("QWEN_BASE_MODEL", "").strip()
    if not base_model:
        return fatal("QWEN_BASE_MODEL is empty")

    try:
        import torch
        from datasets import Dataset
        from peft import LoraConfig, get_peft_model
        from transformers import (
            AutoModelForCausalLM,
            AutoTokenizer,
            DataCollatorForLanguageModeling,
            Trainer,
            TrainerCallback,
            TrainingArguments,
        )
    except ModuleNotFoundError as exc:
        return fatal(
            f"trainer runtime missing ({exc.name}). Install with: "
            "pip install -r requirements-training.txt"
        )

    cuda = torch.cuda.is_available()
    if not cuda and os.environ.get("QWEN_ALLOW_CPU") != "1":
        return fatal(
            "no CUDA GPU detected. Run on a GPU host, or set QWEN_ALLOW_CPU=1 for a "
            "tiny CPU smoke run (slow, not production training)."
        )
    device_note = torch.cuda.get_device_name(0) if cuda else "cpu (smoke mode)"
    print(f"trainer runtime ready on {device_note}", flush=True)

    dataset_path = resolve_dataset()
    rows = load_rows(dataset_path)
    print(f"dataset rows={len(rows)}", flush=True)

    tokenizer = AutoTokenizer.from_pretrained(base_model, trust_remote_code=True)
    if tokenizer.pad_token is None:
        tokenizer.pad_token = tokenizer.eos_token

    texts = [to_text(row) for row in rows]
    ds = Dataset.from_dict({"text": texts}).map(
        lambda batch: tokenizer(
            batch["text"], truncation=True, max_length=MAX_SEQ_LEN, padding="max_length"
        ),
        batched=True,
        remove_columns=["text"],
    )

    model = AutoModelForCausalLM.from_pretrained(
        base_model,
        torch_dtype=torch.bfloat16 if cuda else torch.float32,
        device_map="auto" if cuda else None,
        trust_remote_code=True,
    )
    model = get_peft_model(
        model,
        LoraConfig(
            r=16,
            lora_alpha=32,
            lora_dropout=0.05,
            bias="none",
            task_type="CAUSAL_LM",
            target_modules=["q_proj", "k_proj", "v_proj", "o_proj"],
        ),
    )
    model.print_trainable_parameters()

    output_dir = OUTPUT_ROOT / job_id
    args = TrainingArguments(
        output_dir=str(output_dir),
        num_train_epochs=float(os.environ.get("QWEN_EPOCHS", "3")),
        learning_rate=float(os.environ.get("QWEN_LEARNING_RATE", "2e-5")),
        per_device_train_batch_size=int(os.environ.get("QWEN_BATCH_SIZE", "8")),
        logging_steps=1,
        save_strategy="no",
        report_to=[],
        bf16=cuda,
    )

    class ProtocolCallback(TrainerCallback):
        """Emits the exact lines qwen_training_worker.py parses."""

        def on_log(self, cfg, state, control, logs=None, **kwargs):
            loss = (logs or {}).get("loss")
            total = int(state.max_steps or 0)
            step = int(state.global_step or 0)
            if loss is not None and total:
                print(f"step={step}/{total} loss={float(loss):.6f}", flush=True)

    trainer = Trainer(
        model=model,
        args=args,
        train_dataset=ds,
        data_collator=DataCollatorForLanguageModeling(tokenizer, mlm=False),
        callbacks=[ProtocolCallback()],
    )
    trainer.train()

    output_dir.mkdir(parents=True, exist_ok=True)
    model.save_pretrained(str(output_dir))
    tokenizer.save_pretrained(str(output_dir))

    identifier = f"{base_model}::lora::{job_id}"
    print(f"adapter saved → {output_dir}", flush=True)
    print(f"trained_model={identifier}", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
