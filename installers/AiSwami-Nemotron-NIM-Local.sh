#!/usr/bin/env bash
# Ai Swami · Local Nemotron 3.5 Lightning NIM (NRL-2026-1016-NVIDIA-NIM)
# Runs on YOUR PC (Linux or WSL2) with an NVIDIA GPU, Docker and the NVIDIA Container Toolkit.
# Needs an NGC key:  export NGC_API_KEY=nvapi-...   (from build.nvidia.com / ngc.nvidia.com)
# Untested from Ai Swami's cloud — it cannot reach your PC. Model is large; check GPU memory first.
set -euo pipefail
: "${NGC_API_KEY:?Set NGC_API_KEY first (export NGC_API_KEY=nvapi-...)}"
command -v docker >/dev/null || { echo "Docker not found"; exit 1; }
command -v nvidia-smi >/dev/null && nvidia-smi --query-gpu=name,memory.total,memory.used --format=csv || echo "WARN: nvidia-smi not found"

echo "$NGC_API_KEY" | docker login nvcr.io --username '$oauthtoken' --password-stdin

export LOCAL_NIM_CACHE="${LOCAL_NIM_CACHE:-$HOME/.cache/nim}"
mkdir -p "$LOCAL_NIM_CACHE"

docker run -it --rm \
  --gpus all \
  --shm-size=16GB \
  -e NGC_API_KEY \
  -v "$LOCAL_NIM_CACHE:/opt/nim/.cache" \
  -p 8000:8000 \
  nvcr.io/nim/nvidia/nemotron-3.5-lightning-30b-a3b:latest

# When it says the server is ready, test in another window:
#   curl http://localhost:8000/v1/models
# To let Ai Swami reach it, tunnel port 8000 (e.g. ngrok http 8000) and give Ai Swami the https address.
