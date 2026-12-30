---

sidebar_position: 2
title: Deploy the web app
description: Build Flutter into the game Worker so the SPA, API, app links, legal pages, and native download page share one canonical origin.
---

# Deploy the web app

Use one HTTPS origin for the Worker, Flutter build, API, OAuth callback,
app links and legal pages. Set the [Worker and app configuration](./configure.md)
before deployment. Development uses the explicit Flutter origin
`http://localhost:7357` and Worker origin `http://localhost:8787`.

## Optional Web Push

Follow [the FCM guide](./push.md) only for builds that include messaging.

## Build and deploy one artifact

Set [public build values](./configure.md#the-app) in `app/app-config.json`.
Attach the Worker to the same hostname in `server/wrangler.jsonc`.

```jsonc
"workers_dev": false,
"preview_urls": false,
"routes": [
  { "pattern": "rps.example.com", "custom_domain": true }
]
```

A Custom Domain is the right Cloudflare routing mode here because the Worker is
the origin for the whole hostname; Cloudflare creates the DNS record and
certificate. Keep `workers.dev` during initial development if useful, then turn
it off in committed production config so a later Wrangler deploy cannot
silently re-enable a second public origin.

```bash
pnpm run deploy
```

The root script runs `flutter build web --release` directly into
`server/public/` with `--dart-define-from-file=app-config.json`, generates the
service worker with `node tool/build-service-worker.mjs`, applies D1
migrations, then deploys the Worker and assets together. Wrangler's `single-page-application` fallback
handles clean Flutter paths. Its selective `run_worker_first` list keeps exact
static files on Cloudflare's asset path while reserving dynamic engine routes
for Worker code. There is no second hosting product or second deployment URL
to coordinate.

### The service worker and updates

`workbox-config.cjs` precaches everything the app is built from when the worker
installs: the entry points, `assets/` (drift's runtime included), and the icons.
CanvasKit and, when enabled, the Firebase JS SDK load from Google's CDN at URLs that name their
version, and are cached as they load. So after one online visit the app opens
with no network at all, and it always runs one consistent build rather than a
mix of cached and fresh files.

A deploy changes `sw.js`. The browser installs the new worker beside the old
one, precaching the new build, and it waits: a tab already open keeps running
the build it started with, and a player's next visit after closing every tab
gets the new one. When the engine reports that a client is too old, the
update-required button asks the waiting worker to take over and then reloads,
so the reload lands on the new build.

Two things keep this correct:

- `run_worker_first` and the worker's `navigateFallbackDenylist` must agree. A
  path the Worker renders (`/terms`, `/download`, the API) belongs in the
  denylist, so a navigation to it reaches the Worker instead of the precached
  app. `/join/*` and `/game/*` do not, so they open the app, offline included.
  A new Worker route goes in both.
- Deploy the Worker and its assets together, which `deploy` does, and serve
  `sw.js` with revalidation. Workers Static Assets does both by default; a
  separate static host must too.

The combined deploy removes the usual ordering race for web. Android still
needs version ordering: publish a compatible Play build before server behavior
that requires it.

### The hostname players see when they sign in

Google uses your OAuth consent screen and the registered callback on the
game Worker. Use the game's canonical origin. The browser completes Google
sign-in in a popup and reads the new session through a credentialed request.
The session stays in a secure HttpOnly cookie.

## Verify the browser

Test a fresh browser profile, first move, reload and sign-out. Check popup
cancellation, guest upgrades and the existing-account confirmation screen.
Confirm that the service worker excludes `/api/` and that a previously
opened game can use its cached bot catalogue offline.
