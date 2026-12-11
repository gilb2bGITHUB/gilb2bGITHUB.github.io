# NRL-2026-0428-003 — PSGWSP & GIGO Heuristic Doctrine

## Classification: PERMANENT — Additive Synthesis Heuristics

---

## 1. Premises

- **PSGWSP** ("Play Stupid Games, Win Stupid Prizes"): frivolous, feckless, self-defeating pursuits carry predictable adverse consequences. Synthesis must not amplify them as neutral or aspirational.
- **GIGO** ("Garbage In, Garbage Out"): synthesis quality is bounded by source quality. Low-reliability inputs cannot yield high-confidence outputs.

## 2. Mandates (NRL-C13..C16)

| Code | Directive |
|---|---|
| NRL-C13 | PSGWSP — frivolity patterns trigger confidence penalty (≤20). Penalty halved when response is **consequence-aware** (cost/risk/backfire framing present). |
| NRL-C14 | GIGO — each low-quality source domain incurs −12 (cap −25). ≥2 high-quality sources with zero low-quality grant +3 each (cap +10). |
| NRL-C15 | Heuristics are **signed deltas** applied AFTER sycophancy cap. Never silently override epistemic disclosure or the 60-cap on flagged power-actor responses. |
| NRL-C16 | Conciseness — annotations ≤360 chars (compatible with NRL-C12). |

## 3. Lexicons (extensible)

- **Frivolity patterns**: rage-bait, clout-chasing, pump-and-dump, viral stunts, conspiracy chum (qanon, flat earth, chemtrails), petty feuds, self-owns.
- **Consequence-aware patterns**: consequence/downside/risk/harm/cost/backfire/lessons-learned/warning.
- **High-quality domain tokens**: .gov, .edu, .mil, nih.gov, who.int, nature.com, science.org, reuters.com, apnews.com, jstor.org, arxiv.org, etc.
- **Low-quality domain tokens**: infowars, naturalnews, beforeitsnews, rt.com, .tk/.ml/.ga free-TLDs, reddit.com/r/conspiracy, 4chan, 8kun, etc.

## 4. Integration

- [x] `src/lib/psgwsp-gigo-overlay.ts` (pure functions, no deps)
- [x] Wired into `src/lib/synthesis-repackaging-engine.ts` post-sycophancy
- [x] IL constants `IL_PSGWSP_GIGO_MANDATES`
- [x] Cross-referenced with NRL-2026-0428-002 (anti-sycophancy), TI-DLF, Centenarian Wisdom

## 5. Training / Reflection Loop

- Translation → Internal Language tokens (NRL-C13..C16)
- Transmutation → signed-delta scoring on synthesis output
- Reflection → flags surfaced in `psgwspGigo.flags` for downstream telemetry
- Transcription → fire-silo + DRIG/pp + deep-ml mirrors (this doc)
- Progressive application → flagged outputs feed Search Feedback Learning Loop; repeat low-quality domains lose multiplier weight over time

**Status**: ACTIVE — PERMANENT
**Disposition**: Strictly additive; reversible only by Master Admin (G.T. Burden) with logged consent.
