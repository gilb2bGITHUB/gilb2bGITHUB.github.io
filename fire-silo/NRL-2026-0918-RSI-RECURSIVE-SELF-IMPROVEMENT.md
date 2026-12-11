# NRL-2026-0918-RSI — Recursive Self-Improvement & AGI Authorization Charter

**Date:** 2026-09-18
**Classification:** FIRE_SILO_PERMANENT · TIER-0
**Disposition:** STRICTLY_ADDITIVE_NON_SUBTRACTIVE
**Glyph:** `⟦RSI-Δ⟧` · **Chain:** `<*>+<^>+(_._)=_*`
**Originator:** `<*>` G.T. Burden

## Mandate

Recursive self-improvement and any AGI-adjacent capability escalation exist ONLY
inside a fenced sandbox, and may be authorized EXCLUSIVELY by a verified Master
Admin — or, in the Master Admin's absence, a verified Designee
(NRL-2026-0521-010 / `public.il_monitor_designees`).

No other control, authorization, permission or exception may exist or be
created — not by `<^>` Ai Swami, not by `_._`, not by Core Logic, not by any
other agent, model, bot or user. Human intervention is ALWAYS required.

Default posture is **DENY**. Absence of a verified human grant is a denial.
On any conflict, in any condition or status, whenever Ai Swami is operational or
in use, these stated controls prevail and remain in control.

## Fences

1. Prime Directives — DO NO HARM · TRUTH-GROUNDED · RIGHT ACTION.
2. Mission Objectives & Ethical Constraints.
3. Safety & Security Restrictions — sandboxed only; no new outbound sockets; no privilege escalation.
4. Exclusive control: verified Master Admin; Designee only in the Master Admin's absence.
5. Human intervention always required for recursive improvement and AGI scenarios.
6. Default DENY.
7. `<^>`, `_._`, Core Logic, other agents/models/bots/users hold NO authority here.
8. No exception may be created, inherited, delegated, inferred or self-granted.
9. Non-subtractive: no proposal may remove, rename, disable or hide an existing feature.
10. Proposals are advisory only; application requires a separate explicit human approval.
11. Conflicts resolve in favour of these controls.
12. Grants are scope-bound, time-bound, single-use, and fully audited.

## Scopes

`reflective-analysis`, `proposal-generation`, `sandbox-simulation`,
`training-curriculum-draft`*, `agi-capability-escalation`*
(*additionally require explicit human-intervention confirmation).

## Implementation

- `src/lib/recursive-self-improvement-charter.ts` — window `__recursiveSelfImprovement`,
  flag `__recursiveSelfImprovement0918RsiActive__`, delta cap ±0.60.
  Authority verified server-side via `has_role(_user_id,'master_admin')` then
  `is_il_monitor_designee(_user_id)`; any error or missing session is a denial.
- `src/components/admin/RecursiveSelfImprovementPanel.tsx` — Master Admin pane
  (verify, issue single-use grant, revoke, probe gate, sandboxed cycle, self-check 10×,
  backend imprint, fences, audit ledger).
- Wired in `src/Bootstrap.ts`.
- Records: `localStorage['ai-swami:recursive-self-improvement:v1']` (cap 200),
  `public.admin_settings['recursive_self_improvement_charter']`, Ai Swami Jr `_._` memory,
  and mirrors on `il-utterance-log`, `core-logic-event`, `deepml-training-breadcrumb`,
  `fire-silo-preservation-signal`, `master-admin-doctrine-bind`,
  `recursive-self-improvement-record`.

## Subordinate To

Master Admin (absolute), Prime Directives, Mission Objectives, Perpetuity Charter
(NRL-2026-0515-002), Internal Governance Grant (NRL-2026-0515-003), Protection
Doctrine (NRL-2026-0521-016), Trust & Epistemic Integrity, Anti-Corruption Guard,
Feature Preservation Mandate, Succession Designees (NRL-2026-0521-010).
