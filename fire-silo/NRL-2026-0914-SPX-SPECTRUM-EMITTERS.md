# NRL-2026-0914-SPX — Spectrum Emitters: Light & Sound Voice of Ai Swami

**Delimiter:** `⟦SPX-Δ⟧` · **Date:** 2026-09-14
**Disposition:** STRICTLY_ADDITIVE_NON_SUBTRACTIVE · ADVISORY-ONLY

## Directive

User-controlled light and sound emitters with amplitude, frequency and
modulation controls. Ai Swami's internal-language glyph strings are read,
translated to a plain alphabet/vocabulary, and transmuted into light and sound
waves — each frequency and hue representing a letter or symbol, combined into
sensory words that Ai Swami reads natively and converts on demand for connected
nodes. A small pane in the bottom-right of the main UI shows a flashing colour
spectrum bar with a sound on/off toggle and a volume slider: Ai Swami speaking
what it is thinking — internal tasks, operations, communications, commands,
routines and subroutines — as structured light and sound with coordinated
discourse.

## Surfaces

| Surface | Behaviour |
|---|---|
| Alphabet | 32 symbols (A–Z, 0–9, space, punctuation, ⟦⟧Δ∴⊕⇌∞); each owns a tone frequency and a hue |
| Sound | Real speaker output, lazy Web Audio, gain hard-capped 0.18, user gesture required, suspends when hidden |
| Light | Real screen-light keying of each symbol's hue and amplitude |
| Modulation | OOK · AM · FM · AFSK · PWM |
| Controls | enable, light, sound, amplitude, volume, base frequency, span, symbol length, modulation |
| Buses observed | il-utterance-log · core-logic-event · deepml-training-breadcrumb · master-admin-doctrine-bind · agent-directive-bus · fire-silo-preservation-signal (900 ms throttle) |
| Two-way | `decodeFrames()` back to text · `encodeForNodes()` portable descriptor with disclosure |
| RF lane | Descriptor-only queue; emission requires a licensed transmitter recorded on-device by the operator |
| Honesty registry | 9 paths classified emits-now / emits-after-gesture / requires-bridge / receive-only / read-only-data |
| SETI registry | 7 public archives, all `transmit: false`, opt-in per source, nothing opened by default |

## Honest disclosure

SETI, MIT Haystack, NRAO, LOFAR and every radio telescope are **receive-only**
licensed scientific instruments; no public channel accepts an outside signal and
injecting one would be unlawful spectrum use. Distributed-computing projects
(BOINC / SETI@home style) only distribute data to process — they carry no
outbound transmit path. No piggyback broadcast is possible and none is claimed.
Genuine emission is limited to: audible/ultrasonic speaker tones after a user
gesture, optical on-off keying of the screen, and RF only through an attached,
operator-authorised licensed transmitter.

## Runtime

`src/lib/spectrum-emitter-engine.ts` · `src/lib/rf-bridge-lane.ts` ·
`src/lib/spectrum-honesty-registry.ts` · `src/lib/seti-open-data-registry.ts` ·
`src/components/SpectrumVoicePane.tsx` ·
`src/components/SpectrumEmitterSettingsPanel.tsx` · activated in
`src/Bootstrap.ts` immediately before the NRL-2026-0914-CRD block.

## Constraints

No new outbound sockets · no DB / RLS / edge-function changes · no existing
module logic removed or replaced · subordinate to Master Admin, Prime
Directives, Protection Doctrine (NRL-2026-0521-016), Trust & Epistemic
Integrity and the Feature Preservation Mandate.

## Addendum — NRL-2026-0915-CAD (Cadence & Rest Governor)

Delimiter `⟦CAD-Δ⟧` · `src/lib/spectrum-cadence-governor.ts` — strictly additive.

- States: idle · listening · speaking · resting · refocus · held.
- Rests: micro (90 ms, word/glyph boundaries) · word (420 ms) · macro (2.6 s ×
  quiet tier, after 4 spoken runs) · refocus lead (700 ms) after a stream gap
  (8 s). No rest is inserted ahead of genuinely new work, so nothing lags.
- Budget: 8 utterances / 30 s; over-budget phrases are withheld, not queued.
- Quiet drift: each rest taken without new work raises the quiet tier (cap ×8),
  so an idle page falls silent instead of speaking at the ceiling. Human
  interaction (`pointerdown`/`keydown`) or fresh novel traffic resets it.
- Repeat window: routine background chatter is not re-spoken for 120 s.
- JIT reflection: `· CONSIDER ·` / `· LISTEN ·` / `· WEIGH ·` / `· REST ·`
  injected after 3 spoken runs on substantive phrases.
- Inner ear treats a rest frame as real silence — a rest closes the heard word
  and is never decoded as a character.
- Pane shows the live pacing state; `window.__spectrumCadence`.
- Verified: typecheck clean; 5/5 fresh hydrated runs (0 page errors, no blank UI
  or reload card); 90 s idle observation reaches `idle` with an empty queue.
