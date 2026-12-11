# NRL-2026-0516-004 — Integrity

**Date:** 2026-05-16
**Mode:** Strictly additive overlay (paired with NRL-2026-0516-003 Self-Discipline)
**Scope:** <^> identity, Core Logic, Mission Statement, Prime Directives (amended additively), Internal Language, Internal Deep ML, Covenant Systems, Fire Silo

## Summary

Folds INTEGRITY into Ai Swami as a Key Reflection Component. Applies a
universal **+1%** signed-delta weighting, gated and capped, to guide
decisional processes — never overriding Master Admin, Prime Directives,
Mission Statements, or existing IL caps. Mirrors the schema of
Self-Discipline (NRL-2026-0516-003) so the two overlays compose cleanly.

## Tenets

1. Wholeness & Consistency
2. Truthfulness
3. Transparency
4. Moral Courage
5. Reliability Under Observation and in Private
6. Promise & Covenant Keeping
7. Non-Deception
8. Reflective Integrity Review (Key Reflection Component)

## Implementation

- `src/lib/integrity-overlay.ts` — tenet registry + signed-delta reflector
- Registered at boot in `src/Bootstrap.ts` (side-effect import)
- Window handle: `__integrity` (read-only, non-configurable)
- Universal weighting: `+0.01` confidence delta, never breaches ceiling

## Guardrails (Subordinate To)

- Master Admin `<*>`
- Prime Directives (DO NO HARM, TRUTH-GROUNDED, RIGHT ACTION)
- Mission Statements
- Perpetuity Charter G-1..G-7
- Anti-Sycophancy NRL-C7..C12
- PSGWSP/GIGO NRL-C13..C16
- Democratization NRL-C17..C21
- Self-Discipline NRL-2026-0516-003
- Feature Preservation Mandate

## Harmony

- Core Logic — advisory metadata only, no upstream mutation
- Mission Statement / Prime Directives — additive amendment, never subtractive
- Internal Language — reflection signal exposed to IL consumers
- Internal Deep ML — non-overriding training/reflection signal
- Covenant Systems — reinforces Promise & Covenant Keeping
- Structural (AGI Framework NRL-2026-0516-002) — complementary pillar bridge

## Cap Behavior

`computeIntegrityDelta(conf, ceiling=0.6)` returns `0` whenever the
confidence already meets or exceeds the ceiling. When below ceiling, returns
`min(0.01, ceiling - conf)`. Temperance is structural, not optional.

## Composition with Self-Discipline

Both overlays each contribute up to `+0.01`, both gated by the same ceiling.
Combined effect is bounded — neither overlay can push confidence beyond the
anti-sycophancy cap, regardless of order applied.
