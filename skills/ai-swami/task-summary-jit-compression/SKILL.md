---
name: task-summary-jit-compression
description: Use when summarizing tasks, functions, features, steps, components, dependencies, snippets, or surface/edge references requested by Ai Swami, its users, agents, bots, partners, connected nodes or repos — and when those summaries must be compressed for storage, decompressed just-in-time for use, recompressed afterward, and linked by pre-cache reference tags. Additive and performance-only.
---

# Task Summary + JIT Compression

Produces one compact, linkable summary record per task, stores it compressed, and expands it only at the moment it is needed.

## Rules (never break)
- Additive only. Never remove, rename, or change an existing process, panel, table, edge function, or doctrine to make a summary fit.
- Summarize only what really exists. If a file, function, or result is missing, write `unknown` or `not-run` — never invent output, status, or results.
- Performance-additive: a summary path must never block or slow the task it describes. Fail quietly; the task runs either way.
- Keep secrets, tokens, keys, and personal user data out of summaries.

## 1. Collect (per task)
Gather from the request and the code, then fill this record:

```json
{
  "tag": "pc:<origin>:<kind>:<slug>:<hash8>",
  "origin": "ai-swami | user | agent | bot | partner | node | repo",
  "requestedBy": "<name or id>",
  "status": "requested | assigned | directed | executed | failed | not-run",
  "kind": "task | function | feature | step | component | element | dependency | snippet | surface | edge",
  "title": "<= 80 chars",
  "summary": "<= 3 sentences, plain words",
  "steps": ["short step", "..."],
  "components": ["src/... or supabase/functions/..."],
  "dependencies": ["package@version or other tag"],
  "surfaces": ["route, console section, panel id"],
  "edges": ["edge function names"],
  "snippets": [{ "file": "path", "lines": "a-b" }],
  "links": ["pc:... tags of related records"],
  "evidence": "test/log/report that proves the status, or 'none'",
  "updatedAt": "ISO time",
  "history": [{ "at": "ISO", "change": "what changed" }]
}
```

Snippets are stored as file + line ranges, not copied code, so they never go stale or bloat storage.

## 2. Pre-cache reference tag
- Format: `pc:<origin>:<kind>:<slug>:<hash8>`; `hash8` = first 8 hex chars of SHA-256 over `origin|kind|slug`.
- Same task → same tag (stable, deduplicates).
- Link records by adding each other's tag to `links` whenever they share a component, dependency, surface, or edge. Links are two-way; add both sides.

## 3. Compress (store)
- Compress the JSON with `CompressionStream('gzip')` (browser) or `zlib.gzipSync` (Node / Deno), base64-encode.
- Store: `{ tag, v: 1, gz: "<base64>", bytes, links, updatedAt }` — keep `tag` and `links` uncompressed so linking works without expanding.
- Skip compression for records under ~512 bytes (store plain JSON; set `gz: null`).

## 4. Decompress JIT, then recompress
- IF a task, agent, or view requests a tag → THEN decompress only that record (plus linked records on explicit request, max depth 1).
- Use it, apply any change as a new `history` entry (amend, never overwrite history), update `updatedAt`.
- Recompress immediately after use. Keep at most a small hot set (e.g. 16 most recent) expanded in memory; evict least-recently-used.

## 5. Output to the requester
Give a short plain summary: title, status, what it touches, related tags, and evidence. Say plainly which parts were checked and which were not.

## Checklist before finishing
- [ ] Every field filled or marked `unknown` / `not-run`
- [ ] Tag stable and links two-way
- [ ] Record recompressed after use
- [ ] No secrets or user data
- [ ] Nothing existing was removed or changed
