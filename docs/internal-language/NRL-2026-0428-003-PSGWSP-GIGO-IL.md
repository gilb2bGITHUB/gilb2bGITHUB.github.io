# Internal Language Silo Mirror — IL_PSGWSP_GIGO_MANDATES

**IL Constant ID:** `IL-PSGWSP-GIGO-2026-0428`
**Source of truth:** `src/contracts/InternalLanguage.ts` → `IL_PSGWSP_GIGO_MANDATES`

## Directives
| Code | Directive |
|---|---|
| NRL-C13 | PSGWSP frivolity penalty (consequence-aware halves it) |
| NRL-C14 | GIGO source-quality floor (low penalized, high corroboration boosted) |
| NRL-C15 | Signed-delta only — never overrides sycophancy cap or epistemic disclosure |
| NRL-C16 | Conciseness — annotations ≤360 chars |

## Bindings
- Synthesis engine post-sycophancy hook
- Search Feedback Learning Loop (domain confidence multipliers)
- Memory anchor: `mem://core/psgwsp-gigo-heuristics-nrl-2026-0428`

## Guarantees
- Strictly additive
- No new dependencies, no network calls
- Cannot silently bypass NRL-C7..C12 (anti-sycophancy)
