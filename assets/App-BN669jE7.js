// Compatibility tombstone for the published entry that still imports this
// retired App chunk. This file intentionally has no application dependencies:
// it must execute inside the stale module graph that cannot load the current
// React bundle.
const rescueKey = "ai-swami:retired-entry-rescue:App-BN669jE7:v1";

function showStableShell() {
  const root = document.getElementById("root");
  if (!root) return;
  root.innerHTML = '<main id="ai-swami-first-paint-shell" class="aiswami-first-paint-shell" data-aiswami-first-paint="true" data-aiswami-loader="first-paint" aria-label="AI Swami first paint"><section class="aiswami-first-paint-inner"><img class="aiswami-first-paint-hero" src="/ai-swami-icon.png" alt="AI Swami — credible AI search" width="240" height="240"><p class="aiswami-first-paint-kicker">Grounded AI search</p><h1>AI Swami</h1><p>Credible answers and protected tools remain available while the current release reconnects.</p><form class="aiswami-first-paint-form" action="/" method="get"><input name="q" type="search" placeholder="Ask AI Swami" aria-label="Ask AI Swami"><button type="submit">Search</button></form><nav class="aiswami-first-paint-links" aria-label="Quick links"><a href="/pricing">Pricing</a><a href="/support">Support</a><a href="/shop">Shop</a><a href="/downloads">Downloads</a></nav><div class="aiswami-first-paint-status">Connecting to the current release…</div></section></main>';
}

async function retireStaleEntry() {
  showStableShell();
  let attempts = 0;
  try {
    attempts = Number(sessionStorage.getItem(rescueKey) || "0") || 0;
    if (attempts >= 3) return;
    sessionStorage.setItem(rescueKey, String(attempts + 1));
  } catch {
    // Storage-less browsers still receive the bounded rescue.
  }

  try {
    if ("serviceWorker" in navigator) {
      const registrations = await navigator.serviceWorker.getRegistrations();
      await Promise.allSettled(registrations.map((registration) => registration.unregister()));
    }
  } catch {
    // Continue to cache cleanup.
  }

  try {
    if ("caches" in window) {
      const names = await caches.keys();
      await Promise.allSettled(names.map((name) => caches.delete(name)));
    }
  } catch {
    // Continue to the current document request.
  }

  const destination = new URL("/", window.location.origin);
  destination.searchParams.set("__retired_entry", String(Date.now()));
  window.location.replace(destination.toString());
}

void retireStaleEntry();

// The stale entry expects a default React component. Returning null keeps that
// module contract valid during the short cleanup window before navigation.
export default function RetiredEntryCompatibilityTombstone() {
  return null;
}