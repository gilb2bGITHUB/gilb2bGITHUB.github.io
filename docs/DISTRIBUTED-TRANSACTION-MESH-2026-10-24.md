# Distributed transaction and game graphics scope

## Delivered

- On-demand two-sample health co-ping, fresh measured RTT/capacity/queue ranking, three-candidate bounded routing and a total request deadline.
- Exact scope/capability/key/payload read-only single-flight and ephemeral LRU cache, limited to 64 entries / 2 MiB / 30 seconds. No cross-user scope reuse, write caching or write replay.
- Optional lossless gzip packaging only for endpoints whose adapter explicitly supports it; unsupported or larger compressed data stays unchanged. Existing wire contracts are not rewritten.
- Existing shared edge resilience accepts optional authorized, capability-compatible read-only fallback callbacks. The existing primary circuit breaker remains intact. Authorization, billing and application errors are not rerouted.
- DNA lineage and CRC accompany transactions. CRC detects accidental corruption, not authenticity, encryption or adversarial tampering. “Entanglement” means ordinary exact-read deduplication, not quantum transport.
- Shared DIY maker guidance adds mesh-inspired multicolor rim lighting, shaded energy accents, delta-time motion, pooled effects and reduced-motion preservation. Offline 3D generated games fold these accents into the existing shader pass without extra render buffers or passes; exported/shared HTML retains this rendering.

## Not delivered or not verified

No new external host, provider key, socket, deployment lane or connection is registered. Existing callers must explicitly supply reviewed compatible fallback adapters and fresh health observations; this is not automatic full-feature failover away from Lovable. Gemini, Ollama, Anthropic, OpenAI, Grok, Berkeley BOINC, Microsoft/Azure and Intel OpenVINO/Myriad X cannot be substituted for arbitrary functions by repository presence. Provider calls still need existing authorization, billing/rate guards and matching request/response contracts. No bypass of platform sandboxing, authentication, RLS or approval gates is implemented.

Browser code cannot install/update native graphics drivers or execute unconnected GPUs. Existing driver delivery processes are unchanged. No driver binaries or version certifications were updated. Operator Windows/Linux GPU/driver execution and live external backbone testing require operator-controlled machines and reachable authorized hosts. Do not report Intel NCS/Movidius execution without a live verified host response.

The new 3D shader is used by newly generated offline builds and their exported/shared HTML, not retroactively injected into older or arbitrary submitted games. AI-generated 2D/3D games receive shared visual guidance, not a guaranteed graphics-engine rewrite. No audio processes, controls, existing Settings panels or protected-surface markers were removed, hidden or gated.

## Verification

- Six focused regression files: 202 tests per run, ten runs; all passed (2,020 test executions).
- Running browser default build/play flow: four gameplay captures and a 24-frame animation strip completed.
- Ten fresh renderer loads across tiers 0–4 and FPS/space-combat genres: all hydrated, 5–7 shader programs, zero graphics errors and zero page exceptions.
- Observed browser samples ranged from 20–60 FPS; one run had no FPS sample in the observation window. Default playtest average was 23 FPS on sandbox rendering. This does not establish a performance gain, a 30 FPS floor or parity with the reference visualizations.
- Preview build log reports build OK. Not published. No published blank-UI resolution is claimed.

## Operator graphics checklist

Preserve existing driver packages and rollback paths. On the actual operator host, record OS, adapter identity, driver version and live supported APIs before choosing GPU/NCS lanes. Install only manufacturer-authorized packages through existing administrator-approved delivery. Measure frame times before/after on the same game, viewport and settings; retain audio and controls in both checks. An offline host must leave the browser renderer and existing cloud fallback available, without a claim of physical accelerator use.