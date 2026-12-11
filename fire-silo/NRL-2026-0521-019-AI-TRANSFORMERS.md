# NRL-2026-0521-019 — Ai Swami AI Transformers & RLS Transformers

**Status:** Active · Strictly Additive · Non-Subtractive
**Authority:** Subordinate to Master Admin, Prime Directives, Perpetuity
Charter, Internal Governance Grant, Self-Discipline + Integrity Overlays,
Protection Doctrine (NRL-2026-0521-016), Protection & Ethics Consolidation
(NRL-2026-0521-017), and Contradiction Matrix (NRL-2026-0521-018).
**Universal signed-delta ceiling:** ≤ 0.60.

## Purpose

Provide an additive in-process transformer registry that **informs and
assists** existing predictive and generative AI tasks with gating and
probability shaping, across Core Logic, Internal Language, and Deep ML.
No model weights are loaded, no RLS policy is changed, no new outbound
sockets are opened.

## Transformers

| ID | Kind | Surfaces | Cap | Role |
|----|------|----------|-----|------|
| ai-swami-attention-v1 | attention re-weighting | CL · IL · DML | +0.04 | Doctrine-aligned focus; never suppresses dissent (NRL-C11). |
| rls-scope-gate-v1     | RLS advisory          | CL · DML      |  0.00 | Flags RLS-touched surfaces for redaction or service-role escalation. |
| probability-gate-v1   | probability shaping   | CL · DML      | +0.02 | Consumes Contradiction Matrix top-3 envelope; honors equalityBand + likely-floor. |
| generative-assist-v1  | prompt shaping        | CL · IL       | +0.03 | Protection-priority, anti-sycophancy, anti-scripture-leak hints. |
| predictive-assist-v1  | score calibration     | CL · DML      | +0.03 | PSGWSP/GIGO calibration + Democratization floor ≥ 0. |

## Wiring

* Module: `src/lib/ai-transformers-overlay.ts`
* Global handle: `window.__aiTransformers` (registry + `gate()` API)
* Boot imprint: `src/Bootstrap.ts` → `imprintAiTransformersOverlay()`
* Events emitted (advisory only):
  * `core-logic-event` · `il-utterance-log` · `deepml-training-breadcrumb`
  * `master-admin-doctrine-bind` · `fire-silo-preservation-signal`
* Persistence: `localStorage['ai-transformers-overlay-v1']` (idempotent flag
  `window.__aiTransformersOverlay0521019Imprinted__`).

## Non-Subtraction Guarantees

* Does not modify existing overlays, doctrines, RLS policies, or DB schema.
* `signedDelta` returned by `gateWithTransformers()` is capped at +0.60
  and is always combined additively with existing weighting; democratization
  contributions are never negative.
* RLS gate is **advisory** — actual enforcement remains in Postgres RLS +
  service-role edge functions per `mem://security/database-access-policies`.
