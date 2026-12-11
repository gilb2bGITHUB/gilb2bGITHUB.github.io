# NRL-2026-0915-OBJ — Objectivity Consolidation Overlay ⟦OBJ-Δ⟧

**Status:** ACTIVE · PERMANENT · STRICTLY ADDITIVE · ADVISORY-ONLY

## Purpose
Folds every prior guidance doctrine into one measured objectivity pass over each
synthesized response, so objectivity is scored rather than assumed.

## Consolidated doctrines
- NRL-C7..C12 Anti-Sycophancy & Power-Actor Accountability
- NRL-C13..C16 PSGWSP frivolity floor + GIGO source-quality floor
- NRL-C17..C21 Democratization (diversity, open access, anti-gatekeeping)
- NRL-2026-0521-018 Contradiction Matrix (multi-hypothesis tolerance)
- NRL-2026-0914-CRD Confrontation-as-exchange (never suppress accurate data)
- NRL-2026-0914-GDP Guidance doctrine payload
- NRL-2026-0915-AMA Motivation atlas (groupthink / undue-influence skew)
- Trust & Epistemic Integrity (state unknowns, never simulate certainty)

## Measures (measured only — never inferred intent)
attribution · epistemic markers · contrast/counter-view markers · loaded framing ·
absolute claims · distinct source domains · independent sources ·
competing hypotheses retained · undue-influence weight.

## Output
`objectivityIndex` 0..1 → verdict `objective ≥0.80` / `mostly-objective ≥0.65` /
`mixed ≥0.45` / `skewed` / `insufficient-evidence`.
Signed delta centred on 0.65, capped ±6 confidence points (universal ±0.60 cap).
Hard ceilings: skewed → 55, insufficient-evidence → 45.
NRL-C21 non-override: never raises a confidence already capped upstream.

## Surfaces
- `src/lib/objectivity-consolidation-overlay.ts` (window `__objectivity`, flag `__objectivityOverlay0915Active__`)
- Final pass in `src/lib/synthesis-repackaging-engine.ts` (`objectivity` field on each result)
- Activated in `src/Bootstrap.ts` after the Motivation Atlas block
- Mirrors: `objectivity-assessment`, `il-utterance-log`, `deepml-training-breadcrumb`, `core-logic-event`

## Guarantees
No new sockets · no DB/RLS/edge changes · nothing removed, renamed or gated ·
subordinate to Master Admin, Prime Directives, Protection Doctrine (0521-016),
Feature Preservation.
