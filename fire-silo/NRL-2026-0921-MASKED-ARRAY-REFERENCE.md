# NRL-2026-0921-MASKED-ARRAY — Masked-Array Data-Handling Reference

Delimiter: `⟦MSK-Δ⟧` · Strictly additive · advisory-only · non-subtractive.

## Provenance

Operator-supplied text: the NumPy masked-array migration note ("API changes in the
new masked array implementation"). Stored as a **reference document** only — it is
not executable policy and it does not replace any existing pipeline.

## Recorded reference facts (as stated by the source document)

1. Masked arrays are regular `ndarray` subclasses (`isinstance(x, numpy.ndarray)` is true).
2. `_data` returns a **view** of the masked array as a plain array — no copy.
3. `fill_value` is a property, not a method: read/assign it, never call it.
4. The truth value of a multi-element array is ambiguous — reduce with `any()` / `all()`
   before branching.
5. `mr_` mirrors `r_` concatenation semantics for masked arrays.
6. `anom` returns deviations from the mean (anomalies).

## Derived data-handling rules (advisory)

| Rule | Statement |
| --- | --- |
| `mask-is-companion` | A validity mask travels beside the data buffer; it is never folded into the values. |
| `view-not-copy` | Prefer views over copies when handing buffers between stages. |
| `fill-value-explicit` | Every masked stage declares an explicit fill value; no implicit sentinel. |
| `no-ambiguous-truth` | Never branch on a whole buffer; reduce first. |
| `anomaly-channel` | Deviation-from-mean is a separate advisory channel, additive to raw values. |
| `concat-preserves-mask` | Concatenation/chaining must carry masks forward unchanged. |

## Applied surfaces (additive hints only)

Tensor preprocessing · Graphics Pipeline · MX GraphX ⇄ VChip · Computer Vision ·
DIY Game Maker · DIY Video Maker — covering image, video, 2D/3D generation with or
without audio, rendering and display across local device, server, virtual, networked
and hybrid graphics paths.

Hints are merged into existing payloads **only where a key is absent** — caller values
always win. No renderer, codec, socket, DB, RLS or edge function is changed.

## Honesty

Nothing here measures hardware or claims a performance gain. Benefit figures appear
only where a surface already measures its own runs.
