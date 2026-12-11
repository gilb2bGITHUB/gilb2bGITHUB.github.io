# NRL-2026-0603-003 — Ollama / ngrok Tunnel Sandbox Overlay

**Date:** 2026-06-03
**Classification:** FIRE_SILO_PERMANENT
**Disposition:** STRICTLY_ADDITIVE_NON_SUBTRACTIVE
**Glyph chain:** `<*>+<^>+_._=_*`

## Purpose
Bring the operator-tunneled local Ollama bridge (NRL-2026-0603-002) online in
a strictly gated, sandbox-first posture. Defends against errors,
hallucinations, prompt-injection, malicious files/bots/worms/logic-bombs/
rootkits/DDoS piggybacking, and any subtractive or corrupting payload
attempting to ride the tunnel into Ai Swami, its Admin, Personnel, Users,
Agents, Affiliates, Associates, or Partners.

## Modes
- `observe-sandbox` (default) — reference + status feed remain LIVE; generation
  / chat / embeddings short-circuit with a synthetic observational response.
  No operator text is forwarded to ngrok.
- `authorized-live` — full relay enabled. Requires persisted **Master Admin
  authorization** marker (audit-stamped, revocable).
- `disabled` — generation/chat/embeddings blocked. Reference feed still live.

## Defensive Pipeline
1. Mode gate (reference feed never killed).
2. Outbound payload inspected by Defensive Dark-Web Shell (0521-024) →
   quarantine + dead-letter on hit.
3. In observe-sandbox: synthetic response; nothing leaves the sandbox.
4. In authorized-live: edge fn relays to ngrok → inbound response re-inspected
   + hallucination heuristic (system-prompt leak, glyph-chain mutation,
   overconfident-uncited fabrication). Hit → quarantined.
5. All events mirrored to Core Logic / IL / Deep ML / Security Vendor
   Referral Reporter + Master Admin doctrine-bind.

## Compliance
Subordinate to: Master Admin · Prime Directives · Mission · Perpetuity
Charter · Internal Governance Grant · Feature Preservation Mandate ·
Protection Doctrine (0521-016) · Anti-Corruption Guard (0517-001) ·
Defensive Dark-Web Shell (0521-024) · MCP Ethics Compliance (0526-003) ·
Trust & Epistemic Integrity · NRL-C7..C21.
