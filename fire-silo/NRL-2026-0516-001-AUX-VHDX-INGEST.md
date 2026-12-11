# NRL-2026-0516-001 — Auxiliary VHDX Ingest (Additive Mirror)

**Status:** Permanent · Strictly additive · Master-Admin reversal only

## Ingested nodes
1. `VIRTURAL.vhdx` — 132MB Windows NTFS mirror (Hyper-V bridge target).
2. `smol-bin.x64-2.vhdx` — 36MB FAT32 `SDK_DAEMON` Go x64 mirror (coworkd / session-disk template).

## Wiring (additive)
- Registered in `src/lib/auxiliary-vhdx-node-registry.ts` as read-only mirrors.
- Surfaced as planner hints via `getAuxiliaryNodeHints()` (opt-in; ignored if unknown).
- Rearview summary (`getRearviewSummary()`) provides "side-mirror" trailing telemetry for forward-inertia operations (RAS crawls, neuro-compute plans, Hyper-V bridge routes).

## Aerodynamic shaving
- Only header-derived metadata is shipped to the client; no binary payload.
- Signal strings are deduped and high-noise tokens filtered.
- Mirrors are read-only; no upstream writes, no execution in browser sandbox.

## Negated downsides
- No existing module modified.
- No new permission surfaces.
- No runtime cost beyond a one-time console log at boot.
