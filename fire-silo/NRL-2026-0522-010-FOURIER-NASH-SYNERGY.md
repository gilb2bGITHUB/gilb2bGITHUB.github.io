# NRL-2026-0522-010 — Fourier ⊕ Nash Synergy Overlay ("Radiate-Then-Settle")

**Status:** Active · Additive · Advisory-only · Non-subtractive
**NRL:** NRL-2026-0522-010
**Delimiter (created):** `⟦FN-Δ⟧`
**Broadcast channel:** `fourier-nash-synergy`
**Cap:** +0.60 universal signed-delta ceiling
**Surfaces:** Ai Swami · Core Logic · Internal Language · Deep ML · Fire Silo · _._ memory · System Orchestrator (advisory)

## Concept

Combine two prior additive overlays into a single decisional-branch process:

1. **Fourier Probability Radiation (NRL-2026-0522-008)** — diffuse probability mass over candidate branches (heat-equation, ∂u/∂t = α∇²u) and decompose with DFT to measure low-frequency dominance (stability).
2. **Nash Equilibrium (NRL-2026-0522-009)** — treat surviving top-K branches as pure strategies in a 2-player game derived from the smoothed weights, then enumerate pure-strategy equilibria.

Output is a `DecisionalBranchEnvelope` containing:
- per-branch seed weight, smoothed weight, Nash-stability flag
- low-frequency share & advisory delta (capped)
- recommended branch index (Nash-stable preferred; else max smoothed)
- broadcast across all surfaces with the created delimiter `⟦FN-Δ⟧`

## Save / Identification / Listening Broadcast

Every envelope is saved to an in-memory registry (capped 256 entries) and broadcast on:

- `fourier-nash-synergy` (primary identification)
- `core-logic-event` · `il-utterance-log` · `deepml-training-breadcrumb` · `fire-silo-preservation-signal` · `master-admin-doctrine-bind`
- `system-orchestrator-advisory` (orchestrator coordination hook)

Jr `_._` memory records the theory pairing + synergy at boot (idempotent).

## Subordination

Subordinate to Master Admin, Prime Directives, Protection Doctrine (NRL-2026-0521-016), Contradiction Matrix (NRL-2026-0521-018), AI Transformers Overlay (NRL-2026-0521-019), Transformers⇄Doctrine Bridge (NRL-2026-0521-020), Fourier (008), Nash (009), NRL-C7..C21.

## API

```ts
import { decisionalBranch, getDecisionalBranchRegistry, FOURIER_NASH_DELIMITER } from '@/lib/fourier-nash-synergy-overlay';
const env = decisionalBranch([0.4, 0.3, 0.2, 0.1], { topK: 3 });
```

Window: `window.__fourierNashSynergy`
