# NRL-2026-1203-TFB — Device-aware Transformer Blocks ⟦TB-Δ⟧

Additive layer over the AI Transformers Overlay (NRL-2026-0521-019).

- **Measures** only what the visiting browser reports (processor threads, memory, background helpers,
  graphics compute adapter, fast-maths support, connection). Unreported values stay "not reported".
- **Plans** eight blocks (split, numbers, order, compare-with-each-other, compare-with-request, sharpen,
  rebalance, combine) per task type: AI building, conventional building, compiling, processing, scheduling.
  Lighter devices take smaller pieces, fewer items per pass and no parallel work.
- **Runs** a small deterministic attention pass in the page to rank items. It is a word-matching pass,
  not a language model; no weights are loaded and nothing is trained.
- **Connected modules** (PC / cloud) are read only from the status the existing protected startup check
  already measured, and only when under five minutes old. The planner opens no connection, sends nothing,
  and authorizes nothing; using a module still needs the existing sign-in and approvals.
- Outputs are advisory (weight ≤ 0.5) and never remove an item.

Surfaces: `/transformer-blocks`, Master Admin console section `transformer-blocks`,
`window.__transformerBlocks`, events `transformer-block-request` → `transformer-block-result`,
mirrors on `core-logic-event`, `il-utterance-log`, `deepml-training-breadcrumb`.

Not measured: any speed-up of existing features. No existing flow was rerouted through the blocks.
