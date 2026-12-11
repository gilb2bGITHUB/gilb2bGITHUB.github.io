# NRL-2026-1016-FAST-IMG — Latency-First Image Algorithm (FAST_IMG-Δ)

## Goal
Cut Maker/graphics image latency roughly in half without losing the Gemini 3 Pro
Image quality path.

## Algorithm
1. **Fast lane first.** Send the prompt to `openai/gpt-image-2.5-flare` via
   `POST /v1/images/generations` (quality `medium`, size `1024x1024` unless the
   caller overrides). Measured 5.8–7.4 s per image (low quality) and ~11 s
   (medium) vs ~26 s for Gemini 3 Pro Image.
2. **Terminal errors stop everything.** HTTP 402 (credits) or 403 (access)
   return `null` immediately — no fallback call, no retry.
3. **Fallback lane.** Any other failure (5xx, 429, network, empty body) falls
   back to `google/gemini-3-pro-image` via `POST /v1/chat/completions` with
   `modalities: ["image","text"]` — the exact previous behavior.
4. **Result.** Return `{ image, model, ms }`; `image` is a `data:` URL or
   `null`. The helper never throws.

## Where it runs
- `supabase/functions/_shared/fast-image.ts` — shared helper (`generateImageFast`).
- Wired into: `diy-maker-generate`, `game-prompt-image`, `generate-visualization`,
  `game-graphics-gen`, `ai-render-pipeline`, `vpr-image-generate`.
- **Not** wired into `diy-post-production`: that function edits an existing
  image (image-to-image), which the fast text-to-image lane does not support.
  It stays on Gemini 3 Pro Image by design.

## Operator tooling
- `public/installers/AiSwami-FastImage-Pipeline.ps1` — times both lanes from
  your PC (`$env:LOVABLE_API_KEY=...; .\AiSwami-FastImage-Pipeline.ps1 -Runs 3`).
- `host-sidecar-python/fast_image_bridge.py` — CLI bridge with the same
  flare→gemini algorithm; single prompts or YAML batch files
  (`fast_image_job.example.yaml`).

## Guarantees
Strictly additive: prompts, counts, time budgets, caching and quota logic are
unchanged; only the model/transport choice changed. If the fast lane is down,
every caller behaves exactly as before.
