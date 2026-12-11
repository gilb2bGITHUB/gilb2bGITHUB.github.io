#!/usr/bin/env python3
"""Ai Swami Free Video Maker (NRL-2026-1206-FVM).

Makes a short video from a written description on YOUR OWN computer, using a
free, openly licensed video model. Nothing is paid, nothing is sent to Ai Swami
and no Ai Swami account, key or credit is used.

What it does, and asks you before each step:
  1. reads your graphics card, memory and free disk space (read only);
  2. downloads the chosen free model from Hugging Face (large, one time);
  3. makes the video with your graphics card (this can take a long time);
  4. saves the video and a small record file in a folder you can see.

What it never does: install software, use administrator rights, upload your
files, call a paid service, or pick a different model than the one it showed.

Models (both Apache 2.0, both checked on Hugging Face on Dec 6 2026):
  wan22-5b      Wan-AI/Wan2.2-TI2V-5B-Diffusers   about 34 GB download
  cogvideox-2b  zai-org/CogVideoX-2b              about 14 GB download

Graphics memory limits come from each publisher's own notes; Ai Swami has not
measured them, because its test machine has no graphics card.

Examples:
  python AiSwami-Free-Video-Maker.py --check
  python AiSwami-Free-Video-Maker.py --prompt "A small alien craft flies through a neon city at dusk"
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time

SCHEMA = "aiswami-free-video/1"

MODELS = {
    "wan22-5b": {
        "repo": "Wan-AI/Wan2.2-TI2V-5B-Diffusers", "licence": "Apache 2.0", "download_gb": 34.2,
        "width": 1280, "height": 704, "fps": 24, "max_seconds": 5, "steps": 50, "guidance": 5.0,
    },
    "cogvideox-2b": {
        "repo": "zai-org/CogVideoX-2b", "licence": "Apache 2.0", "download_gb": 13.8,
        "width": 720, "height": 480, "fps": 8, "max_seconds": 6, "steps": 50, "guidance": 6.0,
    },
}
# Graphics memory (GB) thresholds. Keep in step with src/lib/free-video-plan.ts.
VRAM_WAN_DIRECT = 24      # publisher: "at least 24GB VRAM" for the 5B model
VRAM_WAN_OFFLOAD = 12     # with parts kept in main memory; not measured by Ai Swami
VRAM_COG_OFFLOAD = 6      # CogVideoX-2B with parts in main memory and tiled decoding
VRAM_COG_SLOW = 4         # CogVideoX-2B one layer at a time: works, very slow
RAM_MIN_GB = 16
DISK_SPARE_GB = 5
PACKAGES = ["torch", "diffusers", "transformers", "accelerate", "sentencepiece", "ftfy", "imageio", "imageio_ffmpeg"]


def pick_plan(vram_gb, ram_gb, disk_gb, allow_slow=False, want="auto"):
    """Pure rule: which free model, and how, for this measured hardware."""
    def out(model, mode, reason, slow=False):
        return {"ok": model is not None, "model": model, "mode": mode, "slow": slow, "reason": reason}

    if ram_gb is not None and ram_gb < RAM_MIN_GB:
        return out(None, None, "Needs at least %d GB of main memory; this device reports %.0f GB." % (RAM_MIN_GB, ram_gb))
    v = vram_gb or 0
    if want == "wan22-5b":
        cands = ["wan22-5b"]
    elif want == "cogvideox-2b":
        cands = ["cogvideox-2b"]
    else:
        cands = ["wan22-5b", "cogvideox-2b"]
    fits_disk = lambda m: disk_gb is None or disk_gb >= MODELS[m]["download_gb"] + DISK_SPARE_GB
    chosen = None
    short_disk = None
    for m in cands:
        pick = None
        if m == "wan22-5b":
            if v >= VRAM_WAN_DIRECT:
                pick = (m, "direct", False)
            elif v >= VRAM_WAN_OFFLOAD:
                pick = (m, "offload", False)
        else:
            if v >= VRAM_COG_OFFLOAD:
                pick = (m, "offload", False)
            elif v >= VRAM_COG_SLOW:
                pick = (m, "sequential", True)
            elif allow_slow:
                pick = (m, "cpu", True)
        if pick and not fits_disk(m):
            short_disk = short_disk or m
            continue
        if pick:
            chosen = pick
            break
    if not chosen:
        if short_disk:
            return out(None, None, "Needs about %.0f GB of free disk space; %.0f GB is free." % (
                MODELS[short_disk]["download_gb"] + DISK_SPARE_GB, disk_gb))
        if v < VRAM_COG_SLOW:
            return out(None, None, "No graphics card with at least %d GB of its own memory was found. "
                       "On the processor alone one clip can take many hours; add --allow-slow to try anyway." % VRAM_COG_SLOW)
        return out(None, None, "The model you asked for needs more graphics memory than the %.0f GB found." % v)
    model, mode, slow = chosen
    if slow and not allow_slow:
        return out(None, None, "Only a very slow way fits %.0f GB of graphics memory; add --allow-slow to accept that." % v)
    return out(model, mode, "Fits the measured hardware.", slow)


def frame_count(model, seconds):
    m = MODELS[model]
    s = max(1, min(int(seconds), m["max_seconds"]))
    n = m["fps"] * s + 1
    return n - ((n - 1) % 4)  # both models want 4k+1 frames


def ask(question, assume_yes):
    if assume_yes:
        print(question + " [yes, from --assume-yes]")
        return True
    try:
        return input(question + " [y/N] ").strip().lower() in ("y", "yes")
    except EOFError:
        return False


def measure():
    """Read-only hardware reading. Unknown stays None; nothing is guessed."""
    info = {"gpu": None, "vram_gb": None, "ram_gb": None, "disk_gb": None, "source": []}
    try:
        info["disk_gb"] = round(shutil.disk_usage(os.getcwd()).free / 1e9, 1)
    except Exception:
        pass
    try:
        if hasattr(os, "sysconf") and "SC_PHYS_PAGES" in os.sysconf_names:
            info["ram_gb"] = round(os.sysconf("SC_PAGE_SIZE") * os.sysconf("SC_PHYS_PAGES") / 1e9, 1)
        elif sys.platform == "win32":
            import ctypes

            class MS(ctypes.Structure):
                _fields_ = [("l", ctypes.c_ulong), ("m", ctypes.c_ulong), ("total", ctypes.c_ulonglong),
                            ("a", ctypes.c_ulonglong), ("b", ctypes.c_ulonglong), ("c", ctypes.c_ulonglong),
                            ("d", ctypes.c_ulonglong), ("e", ctypes.c_ulonglong), ("f", ctypes.c_ulonglong)]
            ms = MS()
            ms.l = ctypes.sizeof(MS)
            if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(ms)):
                info["ram_gb"] = round(ms.total / 1e9, 1)
    except Exception:
        pass
    smi = shutil.which("nvidia-smi")
    if smi:
        try:
            r = subprocess.run([smi, "--query-gpu=name,memory.total", "--format=csv,noheader,nounits"],
                               capture_output=True, text=True, timeout=15)
            rows = [x.split(",") for x in r.stdout.strip().splitlines() if "," in x]
            if r.returncode == 0 and rows:
                best = max(rows, key=lambda x: float(x[1]))
                info["gpu"] = best[0].strip()
                info["vram_gb"] = round(float(best[1]) / 1024, 1)
                info["source"].append("nvidia-smi")
        except Exception:
            pass
    if info["vram_gb"] is None:
        try:
            import torch  # only if already installed
            if torch.cuda.is_available():
                p = torch.cuda.get_device_properties(0)
                info["gpu"] = p.name
                info["vram_gb"] = round(p.total_memory / 1e9, 1)
                info["source"].append("torch")
        except Exception:
            pass
    return info


def missing_packages():
    import importlib.util
    return [p for p in PACKAGES if importlib.util.find_spec(p) is None]


def generate(model, mode, prompt, image, seconds, seed, out_path):
    import torch
    from diffusers.utils import export_to_video, load_image
    m = MODELS[model]
    frames = frame_count(model, seconds)
    gen = torch.Generator("cpu").manual_seed(seed)
    if model == "wan22-5b":
        from diffusers import AutoencoderKLWan, WanImageToVideoPipeline, WanPipeline
        vae = AutoencoderKLWan.from_pretrained(m["repo"], subfolder="vae", torch_dtype=torch.float32)
        cls = WanImageToVideoPipeline if image else WanPipeline
        pipe = cls.from_pretrained(m["repo"], vae=vae, torch_dtype=torch.bfloat16)
    else:
        from diffusers import CogVideoXPipeline
        if image:
            raise SystemExit("A start picture needs the wan22-5b model; cogvideox-2b works from words only.")
        pipe = CogVideoXPipeline.from_pretrained(m["repo"], torch_dtype=torch.float32 if mode == "cpu" else torch.float16)
        pipe.vae.enable_tiling()
        pipe.vae.enable_slicing()
    if mode == "direct":
        pipe.to("cuda")
    elif mode == "offload":
        pipe.enable_model_cpu_offload()
    elif mode == "sequential":
        pipe.enable_sequential_cpu_offload()
    else:
        pipe.to("cpu")
    kw = dict(prompt=prompt, height=m["height"], width=m["width"], num_frames=frames,
              guidance_scale=m["guidance"], num_inference_steps=m["steps"], generator=gen)
    if image:
        kw["image"] = load_image(image).resize((m["width"], m["height"]))
    video = pipe(**kw).frames[0]
    export_to_video(video, out_path, fps=m["fps"])
    return frames


def main(argv=None):
    ap = argparse.ArgumentParser(description="Ai Swami Free Video Maker: a free model on your own computer.")
    ap.add_argument("--prompt", default="")
    ap.add_argument("--image", default="", help="optional start picture (wan22-5b only)")
    ap.add_argument("--seconds", type=int, default=5)
    ap.add_argument("--model", choices=["auto"] + list(MODELS), default="auto")
    ap.add_argument("--name", default="my-video")
    ap.add_argument("--out-dir", default="aiswami-free-video")
    ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--check", action="store_true", help="show the device reading and plan, then stop")
    ap.add_argument("--allow-slow", action="store_true")
    ap.add_argument("--assume-yes", action="store_true")
    ap.add_argument("--json", action="store_true", help="print the plan as one JSON line")
    # Testing only: plan for stated numbers instead of reading this device.
    ap.add_argument("--simulate", default="", help="vram,ram,disk in GB (testing; never used to generate)")
    a = ap.parse_args(argv)

    print("Ai Swami Free Video Maker. Free model, your own computer, nothing paid, nothing uploaded.")
    simulated = bool(a.simulate)
    if simulated:
        v, r, d = [float(x) for x in a.simulate.split(",")]
        hw = {"gpu": "simulated", "vram_gb": v, "ram_gb": r, "disk_gb": d, "source": ["simulated"]}
    else:
        if not ask("Step 1 of 4. May I read your graphics card, memory and free disk space (read only)?", a.assume_yes):
            print("Stopped. Nothing was read.")
            return 2
        hw = measure()
    plan = pick_plan(hw["vram_gb"], hw["ram_gb"], hw["disk_gb"], a.allow_slow, a.model)
    if a.json:
        print(json.dumps({"schema": SCHEMA, "hardware": hw, "plan": plan}))
    else:
        print("Device: graphics %s, graphics memory %s GB, main memory %s GB, free disk %s GB" % (
            hw["gpu"] or "not found", hw["vram_gb"] if hw["vram_gb"] is not None else "unknown",
            hw["ram_gb"] if hw["ram_gb"] is not None else "unknown", hw["disk_gb"] if hw["disk_gb"] is not None else "unknown"))
        if plan["ok"]:
            m = MODELS[plan["model"]]
            print("Plan: %s (%s, %s), %d x %d at %d frames a second, up to %d seconds, way of running: %s%s" % (
                plan["model"], m["repo"], m["licence"], m["width"], m["height"], m["fps"], m["max_seconds"], plan["mode"],
                " (very slow)" if plan["slow"] else ""))
        else:
            print("No plan: " + plan["reason"])
    if a.check or simulated:
        return 0 if plan["ok"] else 3
    if not plan["ok"]:
        return 3
    if not a.prompt.strip():
        print("Add --prompt \"what the video should show\".")
        return 2
    miss = missing_packages()
    if miss:
        print("These free Python packages are missing: " + ", ".join(miss))
        print("This script does not install anything. To add them yourself, run:")
        print("  python -m pip install torch diffusers transformers accelerate sentencepiece ftfy imageio imageio-ffmpeg")
        print("For an NVIDIA card, get the matching torch build from https://pytorch.org/get-started/locally/")
        return 4
    m = MODELS[plan["model"]]
    if not ask("Step 2 of 4. May I download the free model %s from Hugging Face (about %.0f GB, one time, %s licence)?" % (
            m["repo"], m["download_gb"], m["licence"]), a.assume_yes):
        print("Stopped. Nothing was downloaded.")
        return 2
    if not ask("Step 3 of 4. May I use your graphics card and memory until the video is made? This can take a long time.", a.assume_yes):
        print("Stopped. Nothing was made.")
        return 2
    out_dir = os.path.abspath(a.out_dir)
    if not ask("Step 4 of 4. May I save the video in %s ?" % out_dir, a.assume_yes):
        print("Stopped. Nothing was saved.")
        return 2
    os.makedirs(out_dir, exist_ok=True)
    name = re.sub(r"[^a-z0-9]+", "-", a.name.lower()).strip("-")[:40] or "my-video"
    out_path = os.path.join(out_dir, name + ".mp4")
    t0 = time.time()
    frames = generate(plan["model"], plan["mode"], a.prompt.strip(), a.image, a.seconds, a.seed, out_path)
    took = round(time.time() - t0, 1)
    record = {"schema": SCHEMA, "model": plan["model"], "repo": m["repo"], "licence": m["licence"], "mode": plan["mode"],
              "width": m["width"], "height": m["height"], "fps": m["fps"], "frames": frames, "steps": m["steps"],
              "seed": a.seed, "seconds_taken": took, "hardware": hw, "paid_services_used": 0}
    with open(os.path.join(out_dir, name + ".json"), "w", encoding="utf-8") as f:
        json.dump(record, f, indent=2)
    print("Done in %s seconds: %s" % (took, out_path))
    print("To sharpen and shape it for a TV, console, handheld or phone, give this file to the Ai Swami Local Build script as its source.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
