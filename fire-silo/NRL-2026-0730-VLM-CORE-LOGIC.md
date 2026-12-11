# NRL-2026-0730-VLM-CORE-LOGIC — Visual Language Models in Ai Swami Core Logic

**Status:** Active · Strictly additive · Non-subtractive · Advisory-only
**Code:** `src/lib/visual-language-model-overlay.ts`
**Panel:** Master Admin Console → section `vlm-core-logic`
**Delimiter:** `⟦VLM-Δ⟧` · **Signed-delta cap:** ±0.60

## Purpose

Incorporate Visual Language Models into Ai Swami Core Logic using existing
components — Liquid-Foundation-Model (LFM) style variations, both internal and
from publicly available external repositories — without introducing new
conflicts, new outbound sockets, or new dependencies.

## Bound surfaces (composed, never modified)

| Surface | Binding |
| --- | --- |
| CV plane | `src/lib/computer-vision-service.ts` (consumer-side only) |
| VPU / NPU fabric | `src/lib/accelerator-fabric-registry.ts` → `getSnapshot()` |
| Locutor Transport Agent Fleet | `src/lib/locutor-bot-swarm-synergy.ts` → `dispatchSynergyTask()` |
| Leapfrog Function | distributed-compute-mesh `leapfrog-routing` capability (hop budget 0–6) |
| Transactional DNA + metadata CRC | `src/lib/ecc-sidechain-overlay.ts` → `eccVerifyQuery` / `eccVerifyResponse` + CRC32 |

## LFM variation registry

Internal (5): vision tower (CV), liquid-conv passthrough, state-space velocity
lane, vision→language projector bridge, token merger (endpoint boost).

External public references (4, read-only descriptors for dependency-gap
bridging only): Intel Open Model Zoo (Apache-2.0), MIT HAN Lab efficient-VLM
token-pruning/quantization patterns (MIT), transformers.js vision pipelines
(Apache-2.0), TensorFlow.js vision graph runtime (already installed under
NRL-2026-0518-001).

## Paradigm matrix

1. **Investigation** — enumerate reachable accelerator lanes, compute the
   scaled network memory-capacity passthrough budget.
2. **Orchestration** — dispatch through the Locutor Fleet with redundancy
   branches; apply the leapfrog hop budget.
3. **Optimal coordination** — compute stable data velocity, velocity stability
   (jitter-inverse), and endpoint boost; tattoo the run with a DNA + CRC
   watermark ID stamp.

## Guarantees

- No existing process, feature, or property is renamed, removed, or gated.
- No new outbound sockets; external references route only through
  already-authorized surfaces (openvino-relay sidecar, existing tfjs runtime).
- Every code path is try/catch guarded — ECC or Locutor unavailability degrades
  to a local CRC-only advisory stamp and never throws into callers.
- No database, RLS, or edge-function changes.
