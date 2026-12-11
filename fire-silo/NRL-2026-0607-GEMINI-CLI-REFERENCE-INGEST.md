# NRL-2026-0607 — Gemini CLI Reference Ingest (Additive Only)

**Source:** `google-gemini/gemini-cli` (external, Apache-2.0)
**Mode:** REFERENCE ONLY. Not merged into runtime. Stack is incompatible (Node CLI vs Vite/React).

## Salvaged canonical identifiers

| Constant | Upstream value | Local Ollama tag (default picker) |
| --- | --- | --- |
| `GEMMA_4_31B_IT_MODEL` | `gemma-4-31b-it` | `gemma4:31b-it-qat` (Creator default, NRL-2026-0607-001) |
| `GEMMA_4_26B_A4B_IT_MODEL` | `gemma-4-26b-a4b-it` | `gemma4:26b-a4b-it` |
| `GEMMA_4_E2B_MODEL` | `gemma-4-e2b` | `gemma4:e2b` (edge/efficient, NRL-2026-0720-GEMMA-E2B) |
| `GEMMA_DEFAULT_OLLAMA_TAG` | n/a | `gemma4:31b-it-qat` |

These constants are mirrored in `src/lib/gemma-reference-tags.ts` and asserted
verbatim by `.github/workflows/gemma-reference-tags-gate.yml` via
`scripts/verify-gemma-reference-tags.mjs`. If you update one, update both.

## Salvaged patterns (advisory, NOT auto-applied)
- Dependabot grouped weekly minor/patch updates (npm + github-actions)
- Stale issue / no-response lifecycle workflow (60d stale → 14d close; 14d no-response close)
- Maintainer-only label recursive sync via Native Sub-issues + Markdown task lists
- Issue-type sync via GraphQL `updateIssue(issueTypeId:)`
- esbuild bundling of `chrome-devtools-mcp` with empty-module exclusion plugin
- Windows native sandbox compile via `csc.exe` (.NET Framework 4.0)

## Non-Subtraction
Per Feature Preservation Mandate + CCR-M1: nothing in this dump removes, renames, or replaces any existing AI Swami feature, icon, button, or content. Reference only.
