{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load();

if ("serviceWorker" in navigator) {
  // Only a built app has Workbox's sw.js. Flutter's debug server serves HTML there.
  if (!_flutter.buildConfig.builds.some((build) => build.compileTarget === "dartdevc")) {
    navigator.serviceWorker.register("sw.js").catch((error) => {
      console.warn("App service worker registration failed", error);
    });
  }
}

// CanvasKit and the Firebase JS SDK load from Google's CDN, which the app's
// worker caches as they pass through it. A first visit fetches them before that
// worker controls the page, so the page copies what it loaded into the same
// cache ("eigen-cdn" in workbox-config.cjs), and drops versions of each it no
// longer loads. Without this, the first visit would not open offline.
if ("caches" in self && "PerformanceObserver" in self) {
  const cdn = /^https:\/\/www\.gstatic\.com\/(flutter-canvaskit|firebasejs)\/[^/]+\//;
  new PerformanceObserver(async (entries) => {
    for (const { name } of entries.getEntries()) {
      const loaded = cdn.exec(name);
      if (!loaded) continue;
      try {
        const cache = await caches.open("eigen-cdn");
        if (!(await cache.match(name))) await cache.add(name);
        for (const request of await cache.keys()) {
          const cached = cdn.exec(request.url);
          if (cached && cached[1] === loaded[1] && cached[0] !== loaded[0]) await cache.delete(request);
        }
      } catch {
        // Only a later offline start is at stake, and the next load tries again.
      }
    }
  }).observe({ type: "resource", buffered: true });
}
