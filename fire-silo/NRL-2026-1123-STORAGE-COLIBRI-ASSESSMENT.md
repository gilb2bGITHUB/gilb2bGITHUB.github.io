# Azure Storage reference and local Colibri assessment

Assessed 2026-11-23 UTC. Disposition: reference-only; no new paid service, provider call, cloud account, model download or machine configuration.

## Uploaded reference

`Microsoft.WindowsAzure.Storage_Represents_the_pasted.html` is .NET XML API documentation despite the HTML extension. It documents `Microsoft.WindowsAzure.Storage`, not a storage account or an executable library. Size: 2,844,905 bytes; 4,787 documented members. SHA-256: `b2d819328c01077fca1ca2cfa6fcc22e96982cd7e3f7b1a6b73246782ffe863d`.

It covers Blob, Table, Queue and File operations, serialization, asynchronous cancellation, retry policies, request options and storage credentials. The original documentation is not imported into the browser bundle, installed as a dependency, or treated as executable instructions. This assessment is the compact server-repository reference; it is not a claim that all original members were ingested into model memory or training.

## Applicable storage design

| Reference idea | Applicable use | Boundary |
| --- | --- | --- |
| Blob/file storage | Existing private Cloud storage for approved artifacts | Preserve own-user access, bucket policies and retention consent; no migration or new account |
| Table serialization and partitioning | Existing typed database records and account-scoped identifiers | Azure Table APIs are not interchangeable with current database APIs |
| Cancellation and bounded retries | Bounded local health checks and read-only recovery | Do not retry writes, model downloads or tool execution automatically |
| Streaming/range access | Local engine's documented GGUF/NVMe placement | Remote Blob storage does not establish a memory-mapped local model or low latency |
| Credentials/request headers | Already authorized, server-side adapter contracts | No copied account passwords, exposed keys, invented endpoints or entitlement bypass |

Recommendation: retain existing Lovable Cloud storage and database connections. Do not install the older monolithic .NET library in a React/TypeScript application. If Azure storage is separately requested later, assess current service-specific SDKs and a supported server-side adapter first; require an actual account, permissions, cost evidence and explicit approval before provisioning. Existing sign-in and custom headers do not establish free Azure storage, egress or model inference. Current Cloud usage and local electricity/data costs are not guaranteed zero; this change adds no provider API calls or new billable services.

## Colibri source and release verification

- Official repository: https://github.com/JustVugg/colibri
- User-specified release: https://github.com/JustVugg/colibri/releases/tag/v2.1.0
- Versioned MCP contract: https://github.com/JustVugg/colibri/blob/v2.1.0/docs/MCP_SERVER.md
- Windows launcher example: https://github.com/JustVugg/colibri/blob/0a5504a1dc64f86fcd0fe7db298b0448c730e7e6/c/coli.cmd

The official model server has an OpenAI-compatible default of `http://127.0.0.1:8000/v1`; use the installed `status --json` output for the actual address/model. The official MCP server uses Python stdio and supports hardware detection, recommendation, status and consequential install/start/stop tools. No HTTP MCP endpoint or NPM adapter is inferred from those facts.

Upstream describes C-family engines, GGUF, GPU/RAM/NVMe placement and LLM/vision options. Main-branch capabilities can differ from the user's v2.1.0 archive. GPU compatibility, available memory, model licence, image processing, native acceleration and token throughput must be measured on the operator PC. The earlier claim that disk streaming categorically cannot run large models was too broad: the project describes that technique, but successful performance on this PC remains unverified.

## Applied additive changes

The existing local Colibri inspector now handles both checkout `c/coli` and flat release `coli` layouts. An explicit Python executable can be selected in the PowerShell wrapper. Optional per-action-confirmed checks perform one exact-model local arithmetic inference and a real stdio MCP initialize/list-tools exchange. They never execute MCP tools, install packages, download weights, replace drivers/DLLs, stop existing engines, change ports/tunnels or fall back to paid APIs.

The existing Colibri MoE registrations remain unverified references. LLM, VLM and C/C++ descriptions do not create additional proven online model routes. No external tool content becomes authoritative; Creator directives, RLS, server roles, consent, spending safeguards and existing Claude bridge remain unchanged. The supplied Claude charter pointer, Vite configuration and currently functioning UI/features are preserved.

## Current live blocker and next action

The public Ollama version URL returned HTTP 404 with `ERR_NGROK_3200` during this assessment. It did not return an Ollama version or a model answer. Historical successful answers do not prove the tunnel is online now.

Run the paired inspection files locally from `/installers/AiSwami-Colibri-Inspect.ps1` and `/installers/AiSwami-Colibri-Inspect.py`, using your actual extracted Colibri folder. Instructions: `/installers/AiSwami-Colibri-Connections.md`. Share only secret-free model/address/check output. `C:\Python314` alone is not the Colibri folder. Ai Swami cannot start programs on your PC from this cloud terminal.

An Ollama 11434 forwarding URL does not expose a separate Colibri 8000 server or stdio tools. Cloud activation still requires an operator-approved protected Colibri model address and, for tools, a supported protected HTTP MCP adapter. Do not replace the existing Ollama tunnel or assume another tunnel is included free in your ngrok plan. No new protection policies or public exposure are applied here.

## Verification and reversibility

Tests exercise loopback restrictions, credential stripping, exact model identity, opt-in boundaries, both archive layouts, escaped launcher rejection and actual stdin/stdout handshake sequencing against a protocol fixture. Fixture success is not real Colibri inference or PC availability. Actual Windows/CUDA execution and full Ai Swami-to-Colibri chat/tool flow remain blocked by the missing installation/address and live tunnel.

All changes are confined to inspection scripts, their tests, guidance and this assessment. Existing application/runtime routes and storage authorization are unchanged. Optional checks are off by default; no persistent process or startup configuration is installed. Files can be reverted through normal version control without changing user data or services. Nothing was published by this request.

### Follow-through · 2026-11-28

The user's Ollama Python example is provided as a separate optional local script: `/installers/AiSwami-Ollama-Chat.py`. It uses an exact installed model, explicitly binds the SDK client to loopback, disables environment proxy/redirect routing, limits per-request context/output and verifies model identity before showing the answer. SDK installation is manual and opt-in; no packages were installed into Ai Swami or on the operator PC. It does not equate `gemma4` with `gemma4:26b` or replace Colibri's native protocol.

Verification completed: 20 inspector safety/protocol tests across ten rounds (200 passes), six local-chat policy tests across ten rounds (60 passes), and six existing MoE/PC model tests. PowerShell parsing reported zero errors; preview-served scripts/guides matched their saved bytes; latest preview build reported OK. These tests do not constitute live Windows/CUDA, Colibri inference, protected cloud forwarding or training verification. The current public Ollama version URL again returned HTTP 404 / `ERR_NGROK_3200` on November 28. No new publication, provider call or storage provisioning occurred.