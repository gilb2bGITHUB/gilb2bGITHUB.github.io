# NRL-2026-0522-008 — Fourier Probability Radiation Overlay

**Status:** ACTIVE (additive, advisory-only)
**Date:** 2026-05-22
**Authority:** subordinate to Master Admin, Prime Directives, Protection Doctrine (NRL-2026-0521-016), Contradiction Matrix (NRL-2026-0521-018), AI Transformers Overlay (NRL-2026-0521-019), Transformers⇄Doctrine Bridge (NRL-2026-0521-020), NRL-C7..C21.

## Purpose
Apply Joseph Fourier's heat-equation (∂u/∂t = α∇²u) and harmonic decomposition (Fourier series) to probability shaping across Core Logic / Internal Language / Deep ML. Probability mass "radiates" across neighboring hypotheses like heat through a conductive medium, smoothing pathological spikes while preserving signal; modal decomposition exposes low-frequency stability vs high-frequency noise.

## API
- `diffuseProbabilities(weights, { alpha, steps, floorRatio })` — explicit forward-Euler diffusion on a 1D ring. Non-subtractive guard: output ≥ seed * floorRatio (default 1.0).
- `fourierDecompose(weights, K?)` — naive O(N·K) DFT returning `{k, amplitude, phase}` modes.
- `radiateAndShape(weights, opts)` — combined pass; emits capped advisory delta from low-frequency dominance.
- `imprintFourierProbabilityRadiation()` — idempotent boot-time imprint.

## Constraints
- Strictly additive; never subtractive (floorRatio default = 1.0 preserves seed).
- Advisory only — does NOT mutate transformer weights, DB rows, RLS policies, edge functions, or model parameters.
- Honors +0.60 universal signed-delta ceiling.
- Subordinate to all higher doctrines.

## Surfaces
Core Logic, Internal Language, Deep ML, Master Admin Console, Fire Silo.

## Imprint
Bootstrap → `imprintFourierProbabilityRadiation()` → emits `core-logic-event`, `il-utterance-log`, `deepml-training-breadcrumb`, `fire-silo-preservation-signal`, `master-admin-doctrine-bind`. Window: `window.__fourierProbabilityRadiation`. Flag: `__fourierProbabilityRadiation0522008Imprinted__`.
