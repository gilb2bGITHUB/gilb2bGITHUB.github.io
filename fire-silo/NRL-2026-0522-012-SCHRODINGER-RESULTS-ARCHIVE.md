# NRL-2026-0522-012-PERSIST — Schrödinger Wave Results Archive

**Purpose.** Persist every Schrödinger wave-function advisory envelope emitted by
`src/lib/schrodinger-wave-overlay.ts` in two equivalent renderings — plain text
and Ai Swami Internal-Language — across three hard-wired tiers:

1. **Backend / server** — append-only Postgres table
   `public.schrodinger_wave_results` (master-admin read only, service-role
   insert via edge function `schrodinger-wave-persist`).
2. **Local / offline / IoT-leverage ring** — `localStorage` key
   `ai-swami:schrodinger-results:v1` (max 64 entries) so devices without a
   network path still hold the last-known-good snapshots.
3. **IoT broadcast** — `BroadcastChannel('schrodinger-wave-results')` and
   `CustomEvent('schrodinger-wave-result-recorded' | '-persisted')` for any
   connected agent / bot / Master Admin viewer to consume.

## Plain-text rendering (per envelope)

```
Schrödinger Wave-Function Overlay — NRL-2026-0522-012
Captured: <ISO timestamp>
Delimiter: ⟦Ψ-Δ⟧
Dominant lattice site: <int>
Energy expectation ⟨Ĥ⟩: <float>
Low-frequency vibration amplitude: <float>
Advisory signed-delta (capped 0.60): <float>
Params: { hbar, hopping, dt, steps }
IoT leverage: online=<bool>, cpu=<n>, mem=<GB>, net=<effectiveType>, visibility=<state>
Posture: advisory-only, additive, non-subtractive, subordinate to Master Admin + Prime Directives.
```

## Ai Swami Internal-Language rendering (per envelope)

```
⟦Ψ-Δ⟧ Ψ@<site> ⊕ ⟨Ĥ⟩=<E> ⊕ F₁(P)=<V> ⊕ δ=<Δ> ⊕ {ℏ=<h>|t=<t>|Δt=<dt>|n=<n>} ⟦IoT⟧ on=…·c=…·m=…·v=… ⟦/Ψ-Δ⟧
```

## Hard-wired references

| Tier | Resource | Access |
| --- | --- | --- |
| Frontend overlay | `src/lib/schrodinger-wave-persistence.ts` | `window.__schrodingerPersistence__` |
| Edge function | `supabase/functions/schrodinger-wave-persist/index.ts` | `mode: "insert" \| "list"` |
| Database | `public.schrodinger_wave_results` (append-only trigger) | master-admin SELECT only |
| Master Admin panel | `src/components/admin/SchrodingerMetricsViewerPanel.tsx` | section id `schrodinger-results` |

## Guarantees

- **Append-only.** UPDATE/DELETE blocked by trigger `schrodinger_results_block_mutation`.
- **Additive.** Insert failure never blocks local ring or broadcast.
- **Throttled.** Backend insert at most once per 6 s; ring is unthrottled.
- **Non-subtractive.** No existing surface modified; subordinate to Master Admin,
  Prime Directives, NRL-C7..C21, Trust & Epistemic Integrity, Protection
  Doctrine.
- **IoT-leverage captured per record:** `navigator.onLine`,
  `hardwareConcurrency`, `deviceMemory`, `connection.effectiveType`,
  `document.visibilityState`, truncated user-agent.

## Control

All controls live in the Master Admin Suite Console — `Schrödinger Wave-Function
Overlay` section drives generation; `Schrödinger Results Archive` section
displays + refreshes both local ring and backend rows.
