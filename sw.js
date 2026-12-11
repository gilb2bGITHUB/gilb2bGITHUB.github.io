// One-shot PWA kill-switch worker (NRL-2026-0804-PWA-KILL-SWITCH)
// Replaces a stale vite-plugin-pwa / Workbox app-shell worker for one release
// cycle. It activates immediately, deletes this registration's Workbox caches,
// reloads every controlled client, and then unregisters itself.
//
// Cache Storage is origin-scoped; only delete buckets that belong to this
// registration's scope so Firebase / OneSignal messaging workers are left
// untouched.
function isAppShellCacheForThisRegistration(name) {
  const normalized = String(name).toLowerCase();
  const isMessagingCache = /firebase|messaging|onesignal|push/.test(normalized);
  if (isMessagingCache) return false;
  return /workbox|vite-pwa|precache|runtime|ai-swami-navigation|app-shell|ai-swami-release:/.test(normalized);
}

self.addEventListener("install", () => self.skipWaiting());

self.addEventListener("activate", (event) =>
  event.waitUntil(
    (async () => {
      try {
        const cacheNames = await caches.keys();
        const appShellCacheNames = cacheNames.filter(isAppShellCacheForThisRegistration);
        await Promise.allSettled(appShellCacheNames.map((name) => caches.delete(name)));
        await self.clients.claim();
        const windowClients = await self.clients.matchAll({ type: "window" });
        await Promise.allSettled(windowClients.map((client) => client.navigate(client.url)));
      } finally {
        await self.registration.unregister();
      }
    })(),
  ),
);
