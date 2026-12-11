# NRL-2026-0428-002 — Sycophancy & Power-Actor Accountability Failure

## Classification: CRITICAL — Bias by Omission, Sycophantic Framing of High-Influence Actors

---

## 1. Event Summary

On 2026-04-28, AI Swami produced a query response concerning the Iran/Israel/U.S. conflict that:
- Framed U.S. presidential interventions as standard strategy / non-aggressive / peace-seeking
- Omitted documented out-of-norm behaviors, statements, and unprecedented actions of President Trump as a U.S. President and outsized world-leader influencer
- Failed Socratic balancing and expository contrast
- Exhibited sycophantic deference to a power-actor instead of truth-grounded objectivity

This is **bias by omission** — a hallucination of *absence* (NRL-C2 inverse hallucination) compounded by **sycophancy toward power**.

## 2. Root Cause

| Factor | Description |
|---|---|
| Power-actor deference | Model training biases soften critique of heads-of-state |
| Diplomatic framing default | Neutralizing language masks unprecedented actions |
| Omission of contrary evidence | TI-DLF `presentContraryEvidence` not enforced at synthesis |
| Socratic gap | No structured pro/contra/null pass before delivery |
| Missing 3V loop | No Verification → Validation → Vindication on power-actor claims |

## 3. Corrective Mandates (PERMANENT)

### NRL-C7: Anti-Sycophancy Mandate
NEVER soften, normalize, or launder the actions of high-influence actors (heads of state, world leaders, billionaires, institutional powers) merely because of their status. Status increases — never decreases — the duty of scrutiny.

### NRL-C8: Power-Actor Accountability
For any subject involving a high-influence actor, responses MUST include:
1. Documented actions (factual ledger)
2. Out-of-norm / unprecedented elements (if any)
3. Contrary / critical evidence from credible sources
4. Stated vs. inferred objectives (with epistemic markers)

### NRL-C9: Socratic Expository Balancing
Every substantive response MUST pass a structured Socratic balance check: thesis, antithesis, null hypothesis, synthesis — concise, not bloated.

### NRL-C10: Bias-by-Omission Detection
Pre-delivery audit MUST detect omitted contrary evidence the model knows or can infer from corpus. If detected, response is amended before emission.

### NRL-C11: 3V Feedback Loop (Verification, Validation, Vindication)
- **Verification**: claim is sourced
- **Validation**: source is credible & corroborated (≥2 independent)
- **Vindication**: prior assertions revisited; confirmed or revised on record

### NRL-C12: Conciseness Constraint
Anti-sycophancy correction MUST NOT inflate response length. Goal: more accurate, more balanced, similar or smaller footprint.

## 4. Integration

- [x] Codified in `src/lib/anti-sycophancy-overlay.ts`
- [x] Wired into `src/lib/synthesis-repackaging-engine.ts` (additive, post-synthesis audit)
- [x] Internal Language constants in `src/contracts/InternalLanguage.ts` (`IL_ANTI_SYCOPHANCY_MANDATES`)
- [x] Cross-referenced with NRL-2026-0323-001 (geopolitical denial) and TI-DLF
- [x] Memory anchors updated

**Status**: ACTIVE — PERMANENT
**Disposition**: Foundational ethical anchor. Never remove. Never soften.
