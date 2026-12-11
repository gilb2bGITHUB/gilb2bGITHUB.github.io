# NRL-2026-0522-009 — Nash Equilibrium Overlay

Strictly additive, advisory-only overlay applying John Nash's non-cooperative
equilibrium concept (no player can improve payoff by unilateral deviation) to
multi-agent / multi-hypothesis decision shaping.

## Surfaces
- Core Logic
- Internal Language
- Deep ML
- Fire Silo

## API
- `findPureNashEquilibria(payoffs)` — pure-strategy NE enumeration
- `bestResponse(payoffs, fixedOther, asRow)` — best response per player
- `nashAdvisory(payoffs)` — equilibria + capped advisory delta + notes
- Runtime handle: `window.__nashEquilibrium`

## Guarantees
- Non-subtractive — never lowers any seed payoff
- +0.60 universal signed-delta ceiling
- No mutation of weights, DB rows, RLS policies, edge functions, or model parameters
- Subordinate to: Master Admin, Prime Directives, Protection Doctrine
  (NRL-2026-0521-016), Contradiction Matrix (NRL-2026-0521-018), AI Transformers
  Overlay (NRL-2026-0521-019), Transformers⇄Doctrine Bridge (NRL-2026-0521-020),
  Fourier Probability Radiation (NRL-2026-0522-008), NRL-C7..C21 stack

## Pairing
Pairs naturally with Fourier Probability Radiation (NRL-2026-0522-008):
Fourier smooths and decomposes the probability lattice; Nash identifies stable
strategy profiles within it. Together they form a "radiate-then-settle"
advisory shaping pass.
