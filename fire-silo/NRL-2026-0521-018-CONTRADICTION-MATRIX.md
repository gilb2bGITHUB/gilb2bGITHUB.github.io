# NRL-2026-0521-018 — Contradiction Matrix & Paradigm Resolution Overlay

**Date:** 2026-05-21
**Classification:** CORE_LOGIC / IL / DEEP_ML / FIRE_SILO / MASTER_ADMIN
**Disposition:** STRICTLY_ADDITIVE_GATED

Allows the system to **define** and **resolve** contradictions when 2+
hypotheses cross a "likely" critical-mass threshold. Selects the top 3,
prunes the 3rd if not statistically equal to the top 2, and classifies the
resulting paradigm.

## Thresholds (default)

| Knob | Value | Meaning |
|---|---|---|
| `likely` | 0.45 | Floor a hypothesis must reach to be a candidate |
| `equalityBand` | 0.04 | Spread within which top 3 are considered tied |
| `twoWayBand` | 0.06 | Spread within which top 2 are tied (3rd pruned) |
| `dominantLead` | 0.25 | Above → single-dominant |
| `moreProbableLead` | 0.10 | Above → more-probable; below → less-probable |

## Weighting

Each hypothesis probability is multiplied by `0.5·sourceQuality + 0.5·smeCredibility`
(both default to 1.0 when omitted). PSGWSP/GIGO and Anti-Sycophancy caps
upstream are preserved.

## Outcomes

- `single-dominant` — one hypothesis well ahead
- `more-probable` — clear leader, runners present
- `less-probable` — leader only weakly preferred
- `equally-probable` — top 2 tied, 3rd pruned
- `indeterminate` — top 3 statistically tied (~33/33/33)
- `below-threshold` — nothing crosses `likely`

## API

```ts
import { resolveContradictionMatrix } from '@/lib/contradiction-matrix-overlay';

const result = resolveContradictionMatrix([
  { id: 'h1', label: 'A', probability: 0.51, sourceQuality: 0.9 },
  { id: 'h2', label: 'B', probability: 0.49 },
  { id: 'h3', label: 'C', probability: 0.20 },
]);
// result.outcome === 'equally-probable', result.prunedThird === true
```

## Guarantees

- Pure function — no mutation, no I/O.
- Non-subtractive — only adds explicit uncertainty/multi-hypothesis tagging.
- Subordinate to Master Admin, Prime Directives, NRL-C7..C16, Trust &
  Epistemic Integrity, Protection Doctrine.
- Idempotent imprint flag-gated by `__contradictionMatrix0521018Imprinted__`.
