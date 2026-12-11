# Deep ML Silo Mirror — PSGWSP & GIGO Heuristic Hook

**Hook ID:** `DEEPML-NRL-2026-0428-003`
**Lane:** post-sycophancy synthesis audit (signed delta, additive)

## Signal Surface
- **Inputs:** query, response text, source domain list
- **Outputs:** `{ frivolityDetected, consequenceAware, psgwspPenalty, highQualitySourceCount, lowQualitySourceCount, sourceQualityScore, gigoPenalty, gigoBoost, netConfidenceDelta, annotation, flags[] }`
- **Action:** `confidence = clamp(0, 100, confidence + netConfidenceDelta)` AFTER sycophancy cap.

## Training / Reinforcement Loop
- `flags[]` feed Search Feedback Learning Loop
- Repeat low-quality domains lose multiplier weight over time
- Frivolity-without-consequence patterns flagged for ML reinforcement against amplification

## Backend / Server Reach
- Edge functions consuming synthesis results inherit deltas automatically
- No edge-function code changes required
- Telemetry counters: `psgwsp_flag_count`, `gigo_low_src_count`, `gigo_high_corroboration_count`

## Constraints
- DO NOT introduce new model dependencies
- DO NOT override NRL-C7..C12 (anti-sycophancy) caps
- Strictly additive; reversible only by Master Admin with logged consent
