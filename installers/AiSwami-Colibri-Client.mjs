// Dependency-free Node.js 18+ client for an existing protected Colibri bridge.
// Copilot CLI can invoke this file; no npm install or OAuth/token persistence is performed.
import { pathToFileURL } from 'node:url';

export function bridgeBase(value) {
  const url = new URL(value);
  const loopback = url.protocol === 'http:' && ['127.0.0.1', 'localhost', '::1'].includes(url.hostname);
  const publicHttps = url.protocol === 'https:' && !['127.0.0.1', 'localhost', '::1'].includes(url.hostname);
  if ((!loopback && !publicHttps) || url.username || url.password || url.search || url.hash) {
    throw new Error('Use only a loopback HTTP or public HTTPS bridge address without credentials.');
  }
  return value.replace(/\/+$/, '').replace(/\/v1$/i, '');
}

export function authorizationHeaders(token) {
  if (typeof token !== 'string' || token.length < 32) throw new Error('A private bridge token of at least 32 characters is required.');
  return { Accept: 'application/json', Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' };
}

async function boundedJson(response) {
  const text = await response.text();
  if (text.length > 1_048_576) throw new Error('Bridge response is too large.');
  return JSON.parse(text);
}

export async function listModels(base, token, fetchImpl = fetch) {
  const response = await fetchImpl(`${bridgeBase(base)}/v1/models`, {
    headers: authorizationHeaders(token), redirect: 'error', signal: AbortSignal.timeout(10_000),
  });
  if (response.status !== 200) throw new Error(`Model catalog returned HTTP ${response.status}.`);
  const data = await boundedJson(response);
  if (!Array.isArray(data?.data)) throw new Error('Invalid model catalog.');
  return data.data.slice(0, 128).flatMap((row) => typeof row?.id === 'string' && row.id.length <= 256 ? [row.id] : []);
}

export async function chat(base, token, model, prompt, fetchImpl = fetch) {
  if (typeof model !== 'string' || !model || model.length > 256 || typeof prompt !== 'string' || !prompt.trim() || prompt.length > 32_000) {
    throw new Error('An exact model and a bounded nonempty prompt are required.');
  }
  const response = await fetchImpl(`${bridgeBase(base)}/v1/chat/completions`, {
    method: 'POST', headers: authorizationHeaders(token), redirect: 'error', signal: AbortSignal.timeout(120_000),
    body: JSON.stringify({ model, messages: [{ role: 'user', content: prompt }], max_tokens: 512, stream: false }),
  });
  if (response.status !== 200) throw new Error(`Chat returned HTTP ${response.status}.`);
  const data = await boundedJson(response);
  const text = data?.choices?.[0]?.message?.content;
  if (data?.model !== model || typeof text !== 'string' || !text.trim()) throw new Error('The exact requested model did not return a verified answer.');
  return { model: data.model, text, headroom: response.headers.get('X-AiSwami-Headroom') ?? 'unavailable', transaction: response.headers.get('X-AiSwami-Transaction') ?? null };
}

async function main() {
  const [action = 'models', ...args] = process.argv.slice(2);
  const base = process.env.COLIBRI_BRIDGE_URL ?? 'http://127.0.0.1:8001';
  const token = process.env.COLIBRI_BRIDGE_TOKEN ?? '';
  if (action === 'models') console.log(JSON.stringify({ models: await listModels(base, token) }, null, 2));
  else if (action === 'chat') {
    const modelIndex = args.indexOf('--model');
    const promptIndex = args.indexOf('--prompt');
    if (modelIndex < 0 || promptIndex < 0) throw new Error('Use: node AiSwami-Colibri-Client.mjs chat --model EXACT_MODEL --prompt "QUESTION"');
    const result = await chat(base, token, args[modelIndex + 1], args[promptIndex + 1]);
    console.log(JSON.stringify(result, null, 2));
  } else throw new Error('Supported actions: models, chat');
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().catch((error) => { console.error(error instanceof Error ? error.message : 'Bridge request failed.'); process.exitCode = 1; });
}
