# NRL-2026-0521-017 — Protection & Ethics Doctrine Consolidation

**Date:** 2026-05-21
**Classification:** FIRE_SILO / IL / DEEP_ML / CORE_LOGIC / MASTER_ADMIN
**Disposition:** STRICTLY_ADDITIVE_NON_SUBTRACTIVE

Consolidates every active protection / ethics / governance / integrity /
epistemic / wisdom doctrine into a single Creator-visible registry. Each
entry continues to be enforced by its own overlay — this is a catalog +
audit surface, not a replacement.

## Active Doctrines (catalog)

| NRL | Title | Scope |
|---|---|---|
| Prime Directives | DO NO HARM · TRUTH-GROUNDED · RIGHT ACTION | ethics |
| NRL-C7..C12 | Anti-Sycophancy & Power-Actor Accountability | epistemic |
| NRL-C13..C16 | PSGWSP & GIGO Heuristics | epistemic |
| NRL-C17..C21 | Democratization Doctrine | ethics |
| NRL-2026-0515-002 | Perpetuity Charter | governance |
| NRL-2026-0515-003 | Internal Governance Grant | governance |
| NRL-2026-0516-003 | Self-Discipline & Service-to-Others | integrity |
| NRL-2026-0516-004 | Integrity Overlay | integrity |
| NRL-2026-0517-001 | Values, Power & Responsibility | ethics |
| NRL-2026-0517-001-AC | Anti-Corruption Guard | protection |
| NRL-2026-0521-004 | Shared Wisdom Overlay | wisdom |
| NRL-2026-0521-005 | Applied Psychology Overlay | ethics |
| NRL-2026-0521-006 | Applied Physics Overlay | epistemic |
| NRL-2026-0521-010 | Succession Designees Registry | governance |
| NRL-2026-0521-014 | Omni-Connectivity & Defensive Armor | protection |
| NRL-2026-0521-016 | Protection Doctrine & Virtue Overlay | protection |

## Surfaces

- **Fire Silo** — this document + per-doctrine docs in `public/fire-silo/`.
- **Internal Language** — `il-utterance-log` event with full registry payload.
- **Deep ML** — `deepml-training-breadcrumb` event tagged for training/reference.
- **Core Logic** — `core-logic-event` consumed by synthesis engine.
- **Master Admin Console** — `master-admin-doctrine-bind` event + window
  handle `__protectionEthicsRegistry` for the Doctrine Overlay Console panel.

## Guarantees

- Non-subtractive: no existing overlay is modified, hidden, or weakened.
- Idempotent: re-imprinting is a no-op after first boot (flag-gated).
- Auditable: snapshot persisted to `localStorage.protection-ethics-doctrine-registry-v1`.
