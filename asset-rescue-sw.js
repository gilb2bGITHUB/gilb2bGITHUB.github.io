/**
 * Persistent Asset Rescue Worker (NRL-2026-0818-ASSET-RESCUE)
 * ----------------------------------------------------------
 * Root cause of the recurring "reload recovery" dead end: a RETIRED entry
 * bundle (already in the browser's module graph or HTTP cache) requests a
 * content-hashed chunk that no longer exists. Hosting answers with a redirect
 * or HTML, the module import fails, and none of the current recovery code can
 * possibly run — it lives in the bundle that failed to load.
 *
 * This worker is installed ONCE and survives every future release. It caches
 * nothing and serves nothing from cache. Its only job: when a request for
 * /assets/*.js does not come back as JavaScript, synthesize a dependency-free
 * ES module that cleans up the stale client and performs exactly one bounded
 * document transition. That makes any future stale-entry state self-healing
 * without a user-visible reload card.
 */

const RESCUE_MARKER = "AI_SWAMI_ASSET_RESCUE_V1";

self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (event) => event.waitUntil(self.clients.claim()));

function isHashedAssetModule(url) {
  return url.origin === self.location.origin && /^\/assets\/.+\.js$/.test(url.pathname);
}

function looksLikeJavaScript(response) {
  const type = (response.headers.get("content-type") || "").toLowerCase();
  return type.includes("javascript") || type.includes("ecmascript") || type.includes("module");
}

function rescueModuleSource(assetPath) {
  return `// ${RESCUE_MARKER}
// Synthesized because ${JSON.stringify(assetPath)} is no longer published.
const key = "ai-swami:asset-rescue:v1";
function shell() {
  const root = document.getElementById("root");
  if (!root) return;
  const status = root.querySelector(".aiswami-first-paint-status");
  if (status) status.textContent = "Restoring the full interface automatically\\u2026";
}
async function rescue() {
  shell();
  try {
    if (sessionStorage.getItem(key) === "1") return;
    sessionStorage.setItem(key, "1");
  } catch {}
  try {
    if ("caches" in self) {
      const names = await caches.keys();
      await Promise.allSettled(names.map((n) => caches.delete(n)));
    }
  } catch {}
  try {
    if ("serviceWorker" in navigator) {
      const regs = await navigator.serviceWorker.getRegistrations();
      await Promise.allSettled(
        regs
          .filter((r) => {
            const s = r.active?.scriptURL || r.waiting?.scriptURL || r.installing?.scriptURL || "";
            return s.includes("/sw.js") || s.includes("/service-worker.js");
          })
          .map((r) => r.unregister()),
      );
    }
  } catch {}
  try {
    const url = new URL(window.location.href);
    url.searchParams.set("__are", String(Date.now()));
    window.location.replace(url.toString());
  } catch {
    window.location.reload();
  }
}
void rescue();
export default function AssetRescuePlaceholder() { return null; }
`;
}

function rescueResponse(assetPath) {
  return new Response(rescueModuleSource(assetPath), {
    status: 200,
    headers: {
      "Content-Type": "text/javascript; charset=utf-8",
      "Cache-Control": "no-cache, no-store, must-revalidate",
      "X-AI-Swami-Asset-Rescue": "1",
    },
  });
}

self.addEventListener("fetch", (event) => {
  const request = event.request;
  if (request.method !== "GET") return;

  let url;
  try {
    url = new URL(request.url);
  } catch {
    return;
  }
  if (!isHashedAssetModule(url)) return;

  event.respondWith(
    (async () => {
      try {
        const response = await fetch(request);
        if (response.ok && looksLikeJavaScript(response)) return response;
        return rescueResponse(url.pathname);
      } catch {
        return rescueResponse(url.pathname);
      }
    })(),
  );
});
