// Legacy-path one-shot PWA kill-switch.
// Some returning installs used /service-worker.js instead of /sw.js. Keep this
// same-path replacement for one release cycle so the browser can update and
// retire that worker without first needing fresh application JavaScript.
function isAppShellCache(name) {
  const normalized = String(name).toLowerCase();
  if (/firebase|messaging|onesignal|push/.test(normalized)) return false;
  return /workbox|vite-pwa|precache|runtime|ai-swami-navigation|app-shell|ai-swami-release:/.test(normalized);
}

self.addEventListener("install", () => self.skipWaiting());

self.addEventListener("activate", (event) =>
  event.waitUntil(
    (async () => {
      try {
        const cacheNames = await caches.keys();
        await Promise.allSettled(cacheNames.filter(isAppShellCache).map((name) => caches.delete(name)));
        await self.clients.claim();
        const clients = await self.clients.matchAll({ type: "window" });
        await Promise.allSettled(clients.map((client) => client.navigate(client.url)));
      } finally {
        await self.registration.unregister();
      }
    })(),
  ),
);