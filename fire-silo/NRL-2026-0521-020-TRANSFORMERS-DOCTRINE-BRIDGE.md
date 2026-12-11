# NRL-2026-0521-020 — Transformers ⇄ Doctrine Bridge

**Status:** ACTIVE (additive)
**Date:** 2026-05-21
**Authority:** subordinate to Master Admin, Prime Directives, Charter (NRL-2026-0515-002), Internal Governance Grant (NRL-2026-0515-003), Protection Doctrine (NRL-2026-0521-016), Protection & Ethics Registry (NRL-2026-0521-017), Contradiction Matrix (NRL-2026-0521-018), AI Transformers Overlay (NRL-2026-0521-019).

## Purpose
Apply the active doctrine stack to the AI Transformers + RLS Transformers gating layer as advisory hints + capped signed-delta envelopes for predictive and generative AI tasks across Core Logic / Internal Language / Deep ML.

## Doctrines Bound (12)
- Protection Doctrine (NRL-2026-0521-016)
- VPR — Values/Power/Responsibility (NRL-2026-0517-001)
- Self-Discipline (NRL-2026-0516-003)
- Integrity (NRL-2026-0516-004)
- Anti-Sycophancy C7..C12 (NRL-2026-0428-002)
- PSGWSP/GIGO C13..C16 (NRL-2026-0428-003)
- Democratization C17..C21 (NRL-2026-0428-004)
- Shared Wisdom (NRL-2026-0521-004) — internal-only, scripture-leak guard
- Applied Psychology (NRL-2026-0521-005)
- Applied Physics (NRL-2026-0521-006)
- Daily Wisdom Quotes (NRL-2026-0521-008)
- Contradiction Matrix (NRL-2026-0521-018)

## API
- `gateWithDoctrines(input: GatingInput): DoctrineGatingDecision`
- `window.__transformersDoctrineBridge` exposed at runtime
- `window.__aiTransformers.gateWithDoctrines` extension (additive, non-replacing)

## Constraints
- Strictly additive; never subtractive
- Honors the +0.60 universal signed-delta ceiling
- Does NOT modify DB rows, RLS policies, edge functions, model weights, or existing transformer logic
- Subordinate to all higher doctrines; cannot override Master Admin, Prime Directives, or NRL-C7..C21
- Scripture chapter:verse remains suppressed in general surfaces

## Surfaces
Core Logic, Internal Language, Deep ML, Master Admin Console (doctrine-bind event).

## Imprint
Bootstrap → `imprintTransformersDoctrineBridge()` → emits `core-logic-event`, `il-utterance-log`, `deepml-training-breadcrumb`, `master-admin-doctrine-bind`, `fire-silo-preservation-signal`.
