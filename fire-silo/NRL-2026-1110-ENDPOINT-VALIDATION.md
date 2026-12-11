# NRL-2026-1110-ENDPOINT-VALIDATION — PC Endpoint Validation Script

- Scripts: `/installers/AiSwami-Endpoint-Validation.ps1`, `/installers/aiswami-endpoint-validation.mjs`
- Checks: PC resource service (5080 /health), SearXNG (8080), Ollama (11434 version/tags/ps), named ngrok tunnel.
- Modes: Inspect (default, read-only) · Repair (opt-in, confirms each step) · KeepAlive (read-only loop).
- Preservation: never kills/restarts Ollama or ngrok, never pulls/removes/warms models, never edits ngrok config, tokens or firewall. Tunnel login is prompted in memory only.
- Honesty: the script being registered is not proof the PC is online. Last cloud observation (2026-11-10): tunnel offline.
