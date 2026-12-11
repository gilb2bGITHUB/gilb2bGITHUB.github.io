# NRL-2026-0730-SATVIZ — Satellite Visual Ingest → Glyph Transmutation → VLM Space-Time Projection

**Status:** Active · Strictly additive · Non-subtractive · Advisory-only
**Code:** `src/lib/satellite-visual-ingest-overlay.ts`
**Panel:** Master Admin Console → section `vlm-core-logic` (Satellite Space-Time pane)
**Delimiter:** `⟦SAT-Δ⟧` · **Signed-delta cap:** ±0.60
**Reference source:** https://satellitemap.space — "Satellite Tracker — Live Map of Starlink & 30,000+ Satellites"

## Epistemic disclosure (Trust & Epistemic Integrity, NRL-C7..C21)

This overlay does **not** scrape or embed the third-party map and opens **no new
outbound sockets**. What is ingested are curated *capability + visual-layer
descriptors* of that public surface, plus any frame an operator explicitly hands
in via `ingestExternalFrame`-style `operatorFrames`. Object counts and orbital
shell densities are **order-of-magnitude public estimates**, tagged
`provenance: 'estimate'`. Conjunction and congestion figures are hypotheses,
never measurements.

## Pipeline

1. **Index** — 9 raw-form visual layers (point-cloud / polyline / raster-cell /
   terminator / label-layer) with element counts and normalised densities.
2. **Transmute** — each layer → Internal Glyph Language envelope
   `⟦SAT-Δ⟧ ✦█ ⊕ point-cloud⟨n=7000|ρ=0.94⟩ ⊕ ⟪estimate⟫` + CRC32.
3. **Consult** — Agent Consultation & Reflection through the VLM ⇄ Agent Bus
   (`NRL-2026-0730-VLM-AGENT-BUS`, requester `satviz-ingest`), which runs the
   LFM matrix and returns a DNA + CRC watermark and memory-device allocation.
4. **Extrapolate** — 6 orbital shells (VLEO → GEO) with Kepler period,
   spatial density per 10⁹ km³, and When/Then projections at a selectable
   horizon (30 / 90 / 240 / 720 min) yielding projected congestion, ground
   revisit cadence, and advisory confidence.
5. **Imprint** — Internal Language (`il-utterance-log`), Fire Silo
   (`fire-silo-preservation-signal`), Core Logic (`core-logic-event`),
   Deep ML (`deepml-training-breadcrumb`), Master Admin
   (`master-admin-doctrine-bind`), and Ai Swami Jr `_._` memory
   (ingest → digest → integrate → reflect).

## MX leverage

Conversion budget is sized from the Virtual MX GraphX VChip
(`getVGATelemetry`, `getVGAStatus`, `calculateResourceShare`); when the VChip is
unavailable the overlay degrades to a CPU transmutation path without throwing.

## Surfaces & API

- `window.__satelliteVisualIngest` — `ingest`, `transmute`, `density`,
  `project`, `mxBudget`, `ring`, `metrics`, `clear`
- Internal trigger bus: `satviz-ingest-request` (CustomEvent detail = options)
- Completion bus: `satviz-ingest-complete`

## Guarantees

- No existing process, feature, or property renamed, removed, or gated.
- No new outbound sockets, dependencies, DB, RLS, or edge-function changes.
- Every dependency call is try/catch guarded; failures degrade to local advisory.
