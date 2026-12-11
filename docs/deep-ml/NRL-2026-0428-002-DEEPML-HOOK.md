# Deep ML Silo Mirror — Anti-Sycophancy Audit Hook
**Hook ID:** `DEEPML-NRL-2026-0428-002`
**Lane:** post-synthesis audit (additive, non-blocking on healthy responses)

## Signal Surface
- **Inputs:** raw response text, query, source count, identified power-actor tokens
- **Outputs:** `{ powerActorDetected, sycophancyRiskScore (0-100), omissionRiskScore (0-100), missingDimensions[] }`
- **Action:** when `powerActorDetected && (sycophancyRiskScore ≥ 50 || omissionRiskScore ≥ 80)` → `confidenceScore = min(confidenceScore, 60)`; downstream UI renders with epistemic disclosure markers.

## Training / Reinforcement Loop
- Flagged responses are eligible feedback signals for the Search Feedback Learning Loop
- Domain confidence multipliers may be lowered for sources that repeatedly co-occur with high omission risk on power-actor topics
- Vindication step (NRL-C11) feeds the Synthesis Engine's revision tracker

## Backend / Server Reach
- Edge Functions consuming `synthesis-repackaging-engine` results inherit the cap automatically — no edge-function code change required
- Telemetry counters (sycophancy_flag_count, omission_flag_count) emitted via existing telemetry channel

## Constraints
- DO NOT introduce new model dependencies
- DO NOT alter existing scoring contracts beyond the documented `confidenceScore` cap
- Strictly additive; reversible only by Master Admin (G.T. Burden) with logged consent
