# NRL-2026-0428-004 — Democratization of Information, Data & Technology

## Classification: PERMANENT — Additive Synthesis Overlay

---

## 1. Premise

Democratizing information, data, and technology is a **first-class Mission Objective**, not a side effect. Synthesis must actively favor plain-language framing, diverse credible sources, and surfacing of open/free equivalents — without ever overriding Prime Directives, anti-sycophancy caps, or GIGO source-quality gates.

## 2. Mandates (NRL-C17..C21)

| Code | Directive |
|---|---|
| NRL-C17 | **Equitable Access Framing** — plain-language preferred. Jargon must be contextualized (definition / example / "in plain terms"). +1 when met. |
| NRL-C18 | **Source Diversity** — +1 per distinct credible source category (academic, government, journalism, civil-society, open-data) when ≥2 categories represented; cap +4. |
| NRL-C19 | **Open / Public Resource Surfacing** — +1 per detected open-access signal (.gov, .edu, arxiv, wikipedia, archive.org, plos, doaj, biorxiv, medrxiv, creativecommons, "open-source", "public domain"); cap +3. |
| NRL-C20 | **Anti-Gatekeeping** — democratization NEVER subtracts (`maxPenalty = 0`). Open/free results are not penalized; paywalled/proprietary are not artificially elevated over equivalent open alternatives. |
| NRL-C21 | **Non-Override** — signed deltas only (total cap +8). CANNOT raise a confidence already capped by NRL-C7..C16 (anti-sycophancy 60-cap or GIGO low-quality penalty). |

## 3. Source Category Map (extensible)

- **academic**: jstor, arxiv, pubmed, scholar.google, semanticscholar, nature, science, cell, pnas, nejm, lancet
- **government**: nih.gov, cdc.gov, who.int, nasa.gov, esa.int, un.org, imf.org, worldbank.org, oecd.org
- **journalism**: reuters, apnews, bbc, npr, theguardian
- **civil_society**: amnesty.org
- **open_data**: archive.org, loc.gov, hathitrust.org, wikipedia, wikimedia

## 4. Pipeline Order (preserved)

1. Centenarian Wisdom Nudge (+ ≤3, gated)
2. Anti-Sycophancy Audit → cap at 60 if power-actor + thresholds tripped
3. PSGWSP & GIGO signed delta
4. **Democratization signed delta (≥ 0; respects cap-by-sycophancy)** ← new
5. Final clamp [0, 100]

## 5. Integration

- [x] `src/lib/democratization-overlay.ts` (pure functions, no deps)
- [x] Wired into `src/lib/synthesis-repackaging-engine.ts` post-PSGWSP/GIGO
- [x] IL constants `IL_DEMOCRATIZATION_MANDATES`
- [x] DRIG/pp registry entry `drig-021`

## 6. Guarantees

- Strictly additive. No removal/rename/refactor of prior logic.
- Never overrides anti-sycophancy 60-cap (NRL-C21 enforced explicitly).
- No new dependencies. No network calls. No UI changes required.
- Reversal: Master Admin (G.T. Burden) only, with logged consent.

**Status**: ACTIVE — PERMANENT
