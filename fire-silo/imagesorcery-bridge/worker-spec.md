# ImageSorcery MCP Bridge — Operator Worker Spec (NRL-2026-0919-IMGSORC)

Ai Swami's server cannot dial your machine, and `imagesorcery-mcp` is a Python
program that runs on your hardware (it uses OpenCV + local detection models).
So it is wired the same way as SearXNG, Ollama, Sider and the MSI AI Robot:
**you run it locally, expose it, and Ai Swami reaches it through the existing
authorized MCP client proxy.** Nothing here opens a new outbound socket in the
app, and nothing is simulated — if the server is not running, the panel says so.

## 1. Install and run it (your machine)

Verified 2026-09-19 against imagesorcery-mcp 0.12.0 (install, post-install
model download, server start, and a live MCP handshake + tool list all ran
green):

```bash
python -m venv .venv
. .venv/bin/activate            # Windows: .venv\Scripts\activate
pip install imagesorcery-mcp
imagesorcery-mcp --post-install  # downloads the local detection models (~1-2 min)

# HTTP transport so a tunnel can reach it.
# NOTE: the flag value is "streamable-http" (not "http"); port default is 8000.
imagesorcery-mcp --transport streamable-http --host 127.0.0.1 --port 8765
```

Post-install layout (verified against the package's own scripts
`download_clip_models.py` and `create_model_descriptions.py`):

- `mobileclip_blt.ts` (MobileCLIP, needed for YOLOe text prompts) downloads to
  the **current working directory root** from the Ultralytics assets release
  v8.3.0. It is skipped if the file already exists.
- `models/model_descriptions.json` is created under `models/` with the full
  catalog (YOLOv8/v9/v10/11/12 — detect/seg/pose/obb/cls variants, YOLO-World
  and WorldV2, YOLOE incl. prompt-free, SAM/SAM2/MobileSAM/FastSAM, RT-DETR,
  YOLO-NAS, YOLOv3/v9). It **merges** with an existing file — custom
  descriptions are never overwritten.
- **Custom models (your own training runs):** copy the trained `.pt` file into
  the server's `models/` folder and add one entry to
  `models/model_descriptions.json`, e.g.
  `"my-custom-yolo.pt": "My fine-tuned YOLOv8 detector for <your classes>."`
  Then select it in the ImageSorcery Pipeline panel by typing its filename.
  Re-running `--post-install` will not remove your entry.
- Therefore: run `--post-install` from the same directory you will start the
  server from, and start the server from that directory, so it finds
  `mobileclip_blt.ts` and `models/` where they were placed.

Headless Linux servers: the bundled `opencv-python` needs X11 libraries
(`libxcb.so.1`). If `--post-install` fails with that ImportError, run
`pip uninstall -y opencv-python && pip install --force-reinstall --no-deps opencv-python-headless`
and re-run `--post-install`. Desktop Windows/macOS installs are unaffected.

Local GPU: ImageSorcery uses your installed OpenCV / Torch build, so if a
CUDA-enabled Torch is present on that machine the detection tools use the local
GPU automatically. Ai Swami does not and cannot change that from here.

## 2. Expose it

```bash
ngrok http 8765
# or: cloudflared tunnel --url http://localhost:8765
```

Copy the public HTTPS URL.

## 3. Connect it in Ai Swami

Master Admin → **MCP Client Console** (NRL-2026-0603-004) → paste the tunnel URL
(append the server's MCP path, e.g. `https://<id>.ngrok-free.app/mcp`) → **Probe**.
A successful probe lists the 17 verified ImageSorcery tools: `blur`,
`change_color`, `config`, `crop`, `detect`, `draw_arrows`, `draw_circles`,
`draw_lines`, `draw_rectangles`, `draw_texts`, `fill`, `find`, `get_metainfo`,
`ocr`, `overlay`, `resize`, `rotate`. Calls then flow through the
Master-Admin-gated `mcp-client-proxy` edge function.

## 4. Limits, stated plainly

| Claim | Reality |
| --- | --- |
| Ai Swami installs it for you | No. `pip install` must run on your machine. |
| Sandbox can reach `localhost` | No. A tunnel is required. |
| Tools work without the tunnel | No. The probe fails and the console reports it. |
| Ai Swami can use your GPU directly | No. Only the local process does, on your host. |

Gate: `requires-operator-bridge + master_admin`. Strictly additive ·
non-subtractive · no DB, RLS, or new edge function.
