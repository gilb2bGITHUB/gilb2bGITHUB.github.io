# NRL-2026-0914-GDP — Ai Guidance Doctrine Payload

**Delimiter:** `⟦GDP-Δ⟧`
**Date:** 2026-09-14
**Disposition:** STRICTLY_ADDITIVE_NON_SUBTRACTIVE · ADVISORY-ONLY

## Purpose

Carry Ai Swami's guidance, best practices, protocols, perspectives, philosophy,
values, ethical demands, principles, doctrines, tenets, intents and
positive-productive-effectiveness posture — inside strict safety and security
parameters — with **every priority report**, in three simultaneous formats plus
metadata for internal and external extrapolation, reconciliation and
restoration.

- **plain text** — human readable, one line per doctrine entry
- **SQL data code** — portable `INSERT INTO ai_guidance_doctrine (...)` text
  (data only; never executed, no database is written by this module)
- **Internal-Language glyph** — `⟦GDP-Δ⟧` chain with per-entry glyphs
- **metadata** — NRL, version, entry/category counts, stable CRC-32 checksum,
  authoritative temporal stamp + time-sync record, Master-Admin auto-management
  flag, signed-delta cap, extrapolation/reconciliation/restoration policy,
  subordination chain

24 canonical entries across 16 categories.

## Additional surfaces

| Surface | Behaviour |
|---|---|
| Temporal regression / time-sync reassignment | Backwards clock movement detected; authoritative stamp advanced monotonically so ledger order never inverts |
| Retro-proactive corrections | Reflection · repercussion · correction recorded to a capped lessons ledger with IL mirror |
| Master Admin auto-management | On by default; togglable, emits `master-admin-doctrine-bind` |
| Verified response scenarios | 6 scenarios with open / guided / held gates, verified on every self-check |
| Slice editor (byte-size sampling) | Byte-accurate slice of the payload with investigation + imagination probabilities and an exploration gate |
| Density affinity | Measured lexical density across association, assimilation, customization, innovation, reconnaissance; signed delta capped at ±0.60 |
| Projection inline injection | Query / response / interaction molding with edge clean-and-polish; original always preserved |
| Reconciliation / restoration | Snapshot compared to the canonical in-code doctrine; drift restores and logs a retro-proactive correction |

## Carriage points

- `broadcastThirdPartyReport()` (NRL-2026-0914-3PE) — appends guidance to
  `plain` / `il`, adds `guidance`, `guidanceSql`, `guidanceMeta`.
- `disseminateThirdPartyReports()` (NRL-2026-0914-3PE-DSM) — same carriage on
  every addressed recipient envelope.

## Runtime

`src/lib/ai-guidance-doctrine-payload.ts` · `window.__aiGuidanceDoctrine` ·
activated in `src/Bootstrap.ts` before the 3PE activation.

## Constraints

No new outbound sockets · no DB / RLS / edge-function changes · no existing
module logic removed or replaced · subordinate to Master Admin, Prime
Directives, Mission Objectives, Perpetuity Charter, Internal Governance Grant,
Protection Doctrine (NRL-2026-0521-016) and the Feature Preservation Mandate.

## Verification

Typecheck clean · 5 fresh hydrated browser runs, `selfCheck(10)` 10/10 each ·
guidance observed in plain, IL and SQL form on dispatched envelopes · no page
errors, blank UI or reload card.
