# Deep ML Silo Mirror — Democratization Overlay Hook

**Hook ID:** `DEEPML-NRL-2026-0428-004`
**Lane:** post-PSGWSP/GIGO synthesis overlay (signed delta ≥ 0)

## Signal Surface
- **Inputs:** query, response text, source domain list, pre-capped confidence, cappedBySycophancy flag
- **Outputs:** `{ diversityCount, diversityBoost, openAccessSignals, openAccessBoost, plainLanguageOk, plainLanguageBoost, netConfidenceDelta, annotation, flags[] }`
- **Action:** `confidence = clamp(0, 100, confidence + netConfidenceDelta)`. Delta forced to 0 if `cappedBySycophancy && confidence ≤ 60`.

## Training / Reinforcement Loop
- `flags[]` feed Search Feedback Learning Loop
- Repeated open-access boosts reinforce open-source/public-domain ranking weights
- Plain-language scaffolding success/failure feeds clarity-targeting heuristics

## Backend / Server Reach
- Edge functions consuming synthesis results inherit deltas automatically
- No edge-function code changes required
- Telemetry counters: `demo_diversity_count`, `demo_open_access_count`, `demo_plain_language_pass`, `demo_cap_respected`

## Constraints
- DO NOT introduce new model dependencies
- DO NOT override NRL-C7..C16 caps (NRL-C21 enforced)
- Strictly additive; reversible only by Master Admin with logged consent
