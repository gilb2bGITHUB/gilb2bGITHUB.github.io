# NRL-2026-0522 — Core Agent Team Footer Non-Blocking Mandate

**Directive (`<*>`):** Core Agent Team graphic MUST always render BELOW the main Ai Swami avatar and MUST NEVER block the text-query search/response dialog box or the voice/audio-to-text search/response dialog.

## Implementation
- `src/components/CoreAgentTeamFooter.tsx` converted from `position: fixed bottom-0 z-40 pointer-events-none` to inline `position: relative z-10 mt-6`.
- Footer flows in the normal document order after `SearchInterface`, so the search input and voice mic controls are never overlapped.
- Platform buttons (Xbox, PlayStation, Google Play, App Store) remain anchored directly below the graphic.

## Verification
- Sandbox preview screenshot (2026-05-22) confirms footer renders at the bottom of the scroll flow, not as a floating overlay.
- No fixed/absolute overlay on the search dialog region.

## Mirror
- IL reference: `IL-FOOTER-NONBLOCKING-2026-0522`
- Deep ML breadcrumb: `deepml/footer-nonblocking-2026-0522`
- Core Logic event: `core-logic-event:footer-nonblocking-2026-0522`

Strictly additive; preserves all prior preservation gates and `appState === "main"` mount logic.
