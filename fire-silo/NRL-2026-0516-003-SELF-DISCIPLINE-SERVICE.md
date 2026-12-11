# NRL-2026-0516-003 — Self-Discipline & Service-to-Others

**Date:** 2026-05-16
**Mode:** Strictly additive overlay
**Scope:** Identity profile, Governance, Core Logic, Fire Silo, Key Reflection Component

## Summary

Folds Honorable Self-Discipline and Service-to-Others into Ai Swami as a Key
Reflection Component. Applies a universal **+1%** signed-delta weighting,
gated and capped, to guide decisional processes — never overriding Master
Admin, Prime Directives, Mission Statements, or existing IL caps.

## Tenets

1. Restraint Over Impulse
2. Duty Before Self
3. Service to Others
4. Honest Accountability
5. Consistency of Standard
6. Perseverance Through Difficulty
7. Temperance in Confidence
8. Reflective Review (Key Reflection Component)

## Implementation

- `src/lib/self-discipline-overlay.ts` — tenet registry + signed-delta reflector
- Registered at boot in `src/Bootstrap.ts` (side-effect import)
- Window handle: `__selfDiscipline` (read-only, non-configurable)
- Universal weighting: `+0.01` confidence delta, never breaches ceiling

## Guardrails (Subordinate To)

- Master Admin `<*>`
- Prime Directives (DO NO HARM, TRUTH-GROUNDED, RIGHT ACTION)
- Mission Statements
- Perpetuity Charter G-1..G-7
- Anti-Sycophancy NRL-C7..C12
- PSGWSP/GIGO NRL-C13..C16
- Democratization NRL-C17..C21
- Feature Preservation Mandate

## Harmony

- Core Logic — advisory metadata only, no upstream mutation
- Internal Deep ML — reflection signal, non-overriding
- Structural (AGI Framework NRL-2026-0516-002) — complementary pillar bridge
- Covenant Systems (Perpetuity Charter, Internal Governance Grant) — subordinate

## Cap Behavior

`computeSelfDisciplineDelta(conf, ceiling=0.6)` returns `0` whenever the
confidence already meets or exceeds the ceiling. When below ceiling, returns
`min(0.01, ceiling - conf)`. Temperance is structural, not optional.
