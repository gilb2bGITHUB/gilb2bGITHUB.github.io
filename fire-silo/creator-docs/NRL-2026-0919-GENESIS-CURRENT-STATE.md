# Ai Swami — Current State Report (measured)

**Directive:** `NRL-2026-0919-GENESIS-CURRENT-STATE`
**Measured:** 2026-09-19T16:01:20Z against the live project checkout
**Replaces for current-state purposes:** `Ai Swami 07202026 DISCRIPTION AND STRUCTURE.docx` (July 2026 snapshot, archived beside this report)
**Method:** every figure below was counted from files in the repository. Nothing here is estimated. Anything that could not be measured is labelled `PENDING — operator action` or `ADVISORY — simulated`, never presented as running hardware.

## 1. Measured inventory

| Surface | Count | How it was measured |
| --- | --- | --- |
| Core logic modules (`src/lib/*.ts`) | 521 | file count |
| Core logic sub-folders | 6 | directory count |
| Distinct NRL directive identifiers in source | 177 | unique matches of `NRL-2026-*` across `src/` |
| NRL directives named in the boot sequence | 10 | unique matches in `src/Bootstrap.ts` |
| Overlay state windows (`window.__*`) | 97 | unique matches |
| Persistent local stores (`ai-swami:*` keys) | 154 | unique matches |
| Internal event channels (`CustomEvent` names) | 161 | unique matches |
| Pages / routes | 38 | `src/pages/*.tsx`, matching 38 router paths |
| Interface components | 433 | `src/components/**/*.tsx` |
| Backend functions (`supabase/functions/*`) | 127 | directory count |
| Project memory files (`.lovable/memory/*.md`) | 71 | file count |
| Fire Silo files (`public/fire-silo/**`) | 56 | file count at measurement time |
| Catalogued documents (document index) | 67 | `totalDocuments` in `public/docs/document-index.json` |
| Automated test files | 57 | `*.test.ts*` under `src/` |
| Runtime dependencies | 67 | `package.json` dependencies |
| Platform | React 18.3.1, Vite 5.4.19, TypeScript, Tailwind | `package.json` |

**Note on the July claim of "60+ NRL overlays active".** Measured: 177 distinct NRL identifiers exist in the source and 97 overlays publish a state window, but only 10 directives are named directly in the boot sequence. The honest reading is: the doctrine stack is larger than the July report stated, and it is not uniformly loaded at boot — some overlays load on demand. The July figure is neither confirmed nor denied by the boot path alone.

## 2. Doctrine and governance (current, additive)

Carried forward from July: Prime Directives (DO NO HARM · TRUTH-GROUNDED · RIGHT ACTION), NRL-C7..C21 (Anti-Sycophancy, PSGWSP/GIGO, Democratization), Perpetuity Charter 0515-002, Internal Governance Grant 0515-003, Self-Discipline 0516-003, Integrity 0516-004, Ai Swami Profile 0516-005, VPR 0517-001, Anti-Corruption Guard 0517-001, Shared Wisdom 0521-004, Applied Psychology 0521-005, Applied Physics 0521-006, Daily Wisdom 0521-008, Succession Registry 0521-010, Protection Doctrine 0521-016, Contradiction Matrix 0521-018, AI Transformers 0521-019, Transformers Doctrine Bridge 0521-020, Document Index 0521-021, Close-Cache Dispatch 0521-022, MCP Ethics 0526-003, Feature Preservation.

Added since the July snapshot: PPARR Security Bubble and L1-L5 router (0717), boot recovery telemetry (0730), VLM core logic and agent bus (0730), Index Codex bridge (0731), Qwen assimilation and OASF skill registry (0902), Qwen training lane and internal agent lane (0902), silhouette masking (0903), CVX media descriptors and live training watch (0904), relationship dispatch network (0917), recursively self-improving capability charter under exclusive Master Admin control (0918), and human primacy affirmation — security, safety, wellbeing and support of people outrank every other consideration (0918, TIER-0, loaded before the self-improvement charter).

## 3. Advisory and simulated surfaces (never reported as hardware)

Myriad X structure and protocol, MX virtual prototype switches, MX spherical arc acceleration, Phyzz Bin passthrough, NTVDM x PU fabric, quantum interference bands, quantum sockets, vibrational-wave kernel, and the 12-sensor novel sensor bank are advisory or simulated constructs. They compute recommendations and display state; they do not touch physical silicon. Real accelerator paths that exist are operator-side: Ollama, OpenVINO/NCS, the GPU VM bridge, ImageSorcery, and the Qwen training worker — all of which stay offline until the operator's own machines are online.

## 4. Connectivity — measured status

- **GitHub** — linked and verified this session: live call returned the account `gilb2bGITHUB` with 8 repositories, including the private `Ai-Swami` repository documented here.
- **Backend** — Lovable Cloud (database, auth, storage, functions) live and serving both preview and published addresses.
- **Custom domains** — `https://aiswami.ai` and `https://www.aiswami.ai` both answered HTTP 200; `https://ai-swami-quest.lovable.app` also answered 200.
- **Search-engine surfaces** — `https://aiswami.ai` responds; the comparison doctrine is published at `/docs/search-engine-comparison` with a 15-row workbook and a public landing at `/compare/ai-search-engines`.
- **PENDING — operator action:** YouTube (Google revoked the stored token; re-consent required), Hugging Face rented GPUs (account has no prepaid credits), Meta and Instagram (no access tokens), AdSense (no token), ImageSorcery tunnel, Ollama / OpenVINO / GPU VM hosts (offline until started on the operator's machines).

## 5. Open defects and honest gaps

1. **Canonical address.** The site declares `https://ai-swami-quest.lovable.app` as its canonical origin in the head tags, the per-page SEO component, and the sitemap, while the live custom domain is `https://aiswami.ai`. Both serve identical content, which splits search-engine credit across two addresses. Recommendation: point canonical, `og:url` and the sitemap at `aiswami.ai`, and 301 the subdomain.
2. **A third address appears in the code.** `src/lib/tableau-ghost-mass-distribution.ts` declares `https://aiswamiai.com/` as canonical, which is not among the project's registered domains. Unverified; flagged, not changed.
3. **Public comparison landing carries 8 of the 15 doctrine rows.** Aligned in this update.
4. **Sitemap lists 13 of 38 routes.** Many public surfaces are undiscoverable to search engines.
5. **Self-improvement cycle cannot be demonstrated end-to-end in this sandbox** — the authority check correctly refuses without a live, server-verified Master Admin grant. The authorised path is proven only in automated tests.

## 6. Posture

Strictly additive. Non-subtractive. Advisory-only, signed-delta capped at +0.60. RLS enforced server-side. No expenditure over $50 without Master Admin approval. Human security, safety, wellbeing and support are paramount and supersede every other consideration.
