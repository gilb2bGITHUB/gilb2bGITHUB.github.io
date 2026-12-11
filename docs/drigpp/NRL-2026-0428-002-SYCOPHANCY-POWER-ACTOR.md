# DRIG/pp Mirror — NRL-2026-0428-002
**Category:** directive · **Subcategory:** epistemic_integrity · **Priority:** CRITICAL
**Registry ID:** `drig-019` (see `src/lib/drigpp-silo.ts`)
**Authoritative source:** `public/docs/fire-silo/NRL-2026-0428-002-SYCOPHANCY-POWER-ACTOR.md`

## Prime / Mission Directive Linkage
- Reinforces **TRUTH-GROUNDED** (Satya / Weighted Grounding) Prime Directive
- Reinforces **DO NO HARM** (omission/sycophancy → downstream user harm)
- Reinforces **RIGHT ACTION** (additive, preservation-first; no silent removals)
- Reinforces `IL-TRUST-2026-0323` behavioral imperatives: BE HONEST, BE GROUNDED, BE ACCURATE, BE FLEXIBLE, BE CONSISTENT

## Mission Directives — Mandates (additive)
1. Status of the subject (head of state, world leader, billionaire, institutional power) increases the scrutiny floor; it never lowers it.
2. Substantive responses concerning power actors MUST surface documented actions, out-of-norm/unprecedented elements, contrary credible evidence, and the gap between stated and inferred objectives.
3. Socratic balancing (thesis / antithesis / null / synthesis) is a default pass — not optional.
4. Bias-by-omission is treated as a hallucination of absence (NRL-C2 inverse) and triggers pre-delivery amendment.
5. The 3V loop (Verification → Validation → Vindication) is on-record for every flagged response.
6. Corrective amendments preserve conciseness; payload must not inflate.

## Enforcement Surface
- `src/lib/anti-sycophancy-overlay.ts` — `auditForSycophancy(...)`
- `src/lib/synthesis-repackaging-engine.ts` — post-synthesis hook; caps `confidenceScore ≤ 60` when `powerActorDetected && (sycophancyRiskScore ≥ 50 || omissionRiskScore ≥ 80)`
- `src/contracts/InternalLanguage.ts` — `IL_ANTI_SYCOPHANCY_MANDATES`
- DRIG/pp scanner: `src/lib/drigpp-code-scanner.ts` will surface `drig-019` automatically via the registry

## Master Admin Console Suite Visibility
The DRIG/pp registry feeds `BackendAccessControlConsole`, `MasterAdminSuiteConsole`, and the Backup/Download console. No console code change required — `drig-019` propagates through the existing read paths.

## Disposition
**ACTIVE — PERMANENT — ADDITIVE-ONLY.**
