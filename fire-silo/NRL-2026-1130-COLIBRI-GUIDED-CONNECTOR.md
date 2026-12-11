# NRL-2026-1130 · Comprehensive guided Colibri PC connector

## Purpose
`public/installers/AiSwami-Colibri-Connect.ps1` is an additive guided wrapper around the existing protected Colibri bridge. It composes inspection, local bridge startup, optional separately approved public forwarding, exact-catalog selection, one optional local inference check, and a secret-free connection report. It does not replace the bridge, inspector, Local Chat, model registry, account controls, or provider routes.

## Actions
- `Check` (default): inspect existing Colibri port 8000 and protected bridge port 8001. No token, inference, service change, report write, tunnel or billing change.
- `ConnectLocal`: securely obtain the bridge token in-process, start or reuse the token-protected loopback bridge, and verify its exact model catalog. No public exposure or inference unless `-TestAnswer` is also supplied.
- `ConnectPublic`: require both a reserved root HTTPS `-PublicUrl` and `-ProtectedExposureApproved`; compose the existing guarded additional-ngrok launcher and verify public health, anonymous denial and authenticated catalog. Existing Ollama and ngrok agents are preserved.
- `Verify`: require an already running protected local bridge and perform one exact-model answer check. It starts no service or tunnel.

## Cost and authorization boundaries
The script calls only Colibri loopback through the protected local bridge. It has no external provider URL, API-key, OAuth-token, arbitrary-header, OpenRouter or paid-fallback path. Thus it incurs no external model inference charge from Ai Swami; this is not a claim that PC electricity, network, tunnel-plan, Lovable Cloud or hosting usage is free.

Signed-in users may use their own external provider billing only through a separately implemented, verified personal provider connection and authorization. This script does not create that connection, transfer Ai Swami/Creator credits, accept provider credentials, or enable project-funded inference for ordinary users. Existing server role checks, RLS, consent and spending gates remain unchanged.

## Evidence and persistence
The local JSON report contains action/time, loopback/public origins, catalog/model count, exact model and finish reason when tested, inference route/status, and explicit cost/billing scope. It excludes the token, authorization headers, prompt, answer text, provider credentials and user account data. Catalog success is not inference success. A local inference success is not proof that Lovable Cloud can reach Colibri until the public origin/token are configured and `/local-chat` returns `colibri-pc` with the exact requested model.

The existing MoE Colibri runtime/MCP references remain advisory and unverified until measured. The guided connector does not mark lanes online, execute MCP tools, load a model automatically, pull weights, run `coli setup`, alter CUDA/drivers, or expose raw port 8000.
