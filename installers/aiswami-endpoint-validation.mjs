#!/usr/bin/env node
// Ai Swami endpoint validation (Node 18+, Windows/macOS/Linux). Read-only:
// never starts, stops, pulls or warms anything. Mirrors AiSwami-Endpoint-Validation.ps1 Inspect mode.
// Usage: node aiswami-endpoint-validation.mjs [--json]
// Optional env: AISWAMI_TUNNEL_USER / AISWAMI_TUNNEL_PASS (never printed).
const cfg = {
  ollama: process.env.AISWAMI_OLLAMA_URL || "http://localhost:11434",
  tunnel: process.env.AISWAMI_TUNNEL_URL || "https://spotted-starring-frayed.ngrok-free.dev",
  resource: process.env.AISWAMI_RESOURCE_URL || "http://localhost:5080",
  searxng: process.env.AISWAMI_SEARXNG_URL || "http://localhost:8080",
  models: (process.env.AISWAMI_MODELS || "nomic-embed-text,llama3.2,qwen2.5:7b,gilb2b/aiswamiai.com").split(","),
};
const results = [];
const add = (name, status, detail) => results.push({ name, status, detail, at: new Date().toISOString() });
async function probe(url, headers = {}, ms = 6000) {
  try {
    const r = await fetch(url, { headers, signal: AbortSignal.timeout(ms) });
    return { ok: r.ok, code: r.status, body: await r.text() };
  } catch (e) { return { ok: false, code: 0, body: String(e?.message || e) }; }
}
const tunnelHeaders = { "ngrok-skip-browser-warning": "1" };
if (process.env.AISWAMI_TUNNEL_USER && process.env.AISWAMI_TUNNEL_PASS) {
  tunnelHeaders.Authorization = "Basic " + Buffer.from(`${process.env.AISWAMI_TUNNEL_USER}:${process.env.AISWAMI_TUNNEL_PASS}`).toString("base64");
}
const res = await probe(`${cfg.resource}/health`);
add("pc-resource-service", res.ok && res.body.includes("ai-swami-pc-resource") ? "pass" : "warn", `${cfg.resource}/health`);
const sx = await probe(`${cfg.searxng}/`);
add("searxng", sx.ok ? "pass" : "warn", cfg.searxng);
const v = await probe(`${cfg.ollama}/api/version`);
if (v.ok) {
  add("ollama-local", "pass", v.body.trim());
  const tags = await probe(`${cfg.ollama}/api/tags`);
  const installed = tags.ok ? JSON.parse(tags.body).models.map((m) => m.name) : [];
  for (const m of cfg.models) {
    const hit = installed.includes(m) || installed.includes(`${m}:latest`);
    add(`model:${m}`, hit ? "pass" : "warn", hit ? "installed (inference not run)" : `not installed (ollama pull ${m})`);
  }
  const ps = await probe(`${cfg.ollama}/api/ps`);
  if (ps.ok) add("ollama-loaded", "pass", JSON.parse(ps.body).models.map((m) => m.name).join(", ") || "none");
} else add("ollama-local", "fail", v.body);
const t = await probe(`${cfg.tunnel}/api/version`, tunnelHeaders, 10000);
if (t.ok && t.body.includes('"version"')) add("ngrok-tunnel", "pass", "online, Ollama answered");
else if (t.code === 401) add("ngrok-tunnel", "pass", "online and protected (401 without login)");
else add("ngrok-tunnel", "fail", t.code === 404 || t.body.includes("ERR_NGROK_3200") ? "offline (ngrok 404)" : `code=${t.code}`);
if (process.argv.includes("--json")) console.log(JSON.stringify({ tool: "aiswami-endpoint-validation", version: "1.0.0", results }, null, 2));
else for (const r of results) console.log(`[${r.status.toUpperCase()}] ${r.name} - ${r.detail}`);
process.exitCode = results.some((r) => r.status === "fail") ? 1 : 0;
