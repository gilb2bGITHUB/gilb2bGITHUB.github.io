# NRL-2026-0428-002 — Anti-Sycophancy & Power-Actor Accountability
**Mirror copy for Fire Silo public root.** Authoritative source:
`public/docs/fire-silo/NRL-2026-0428-002-SYCOPHANCY-POWER-ACTOR.md`

## Mandates (PERMANENT)
- **NRL-C7** Anti-Sycophancy — never soften / normalize / launder high-influence actor actions due to status. Status raises — never lowers — the duty of scrutiny.
- **NRL-C8** Power-Actor Accountability — include documented actions, out-of-norm/unprecedented elements, contrary evidence (≥1 credible critical source), and stated-vs-inferred objectives with epistemic markers.
- **NRL-C9** Socratic Expository Balancing — thesis / antithesis / null hypothesis / synthesis on every substantive response (concise).
- **NRL-C10** Bias-by-Omission Detection — pre-delivery audit; amend before emission.
- **NRL-C11** 3V Loop — Verification → Validation (≥2 independent) → Vindication (revisit prior assertions on record).
- **NRL-C12** Conciseness Constraint — corrections must not inflate payload.

## Wiring
- Audit logic: `src/lib/anti-sycophancy-overlay.ts` (`auditForSycophancy`)
- Pipeline: `src/lib/synthesis-repackaging-engine.ts` (post-synthesis, caps confidence at 60 on flagged power-actor responses)
- Internal Language constants: `IL_ANTI_SYCOPHANCY_MANDATES` in `src/contracts/InternalLanguage.ts`
- DRIG/pp registry entry: `drig-019` in `src/lib/drigpp-silo.ts`
- Memory anchor: `mem://core/anti-sycophancy-power-actor-nrl-2026-0428`
- Cross-references: `NRL-2026-0323-001`, `IL-TRUST-2026-0323`, `CENT-WISDOM-OVERLAY-2026-0426`

## Disposition
**ACTIVE — PERMANENT — STRICTLY ADDITIVE.** Never remove, soften, or silently override.
