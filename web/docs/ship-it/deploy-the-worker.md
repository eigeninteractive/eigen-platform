---

sidebar_position: 1
title: Deploy the Worker
description: The fifteen lines of glue that turn a GameModule into a Worker, what wrangler.jsonc must declare, running it locally with nothing simulated away, and the first-deploy checklist.
---

# Deploy the Worker

Your game's server is a single Cloudflare Worker. It owns its own domain,
database and players, and it is about fifteen lines of glue around your
`GameModule`.

## The glue

Two pieces, both from `@eigeninteractive/server`:

```ts
// src/index.ts
import { BaseGameDO, createEngine } from "@eigeninteractive/server";
import gameModule from "./module/index.js";

// 1. Bind the game's Durable Object to your game module + D1.
export class GameDO extends BaseGameDO<Env> {
	protected readonly gameModule = gameModule;
	protected d1(env: Env) {
		return env.MY_D1;
	}
}

// 2. Export the Worker.
export default createEngine({
	gameModule,
	appName: "Rock Paper Scissors",
	d1: (env: Env) => env.MY_D1,
	gameDO: (env: Env) => env.GAME_DO,
	// Optional feature blocks, omit to leave a feature off:
	// deepLink:  { android: {…}, apple: {…} },
	// avatars:   { bucket: (env) => env.AVATARS },
	// site:      { tagline: "…", primaryColor: "#…", operator: {…} },
	// lifecycle: { guestMaxAgeMs: … },
});
```

You pass **accessors, not binding names**. The engine reads each binding off
_your_ `Env`, so you can call them whatever you like in `wrangler.jsonc`, and the
config's type parameters infer from the accessors.

## What `wrangler.jsonc` declares

The `GameDO` Durable Object (SQLite storage, via the `exports` field), your D1
database, a daily lifecycle trigger and an hourly [commerce recovery](../build-a-game/monetization.md#recover-missed-purchases-and-changes)
trigger (`0 * * * *`, idle when commerce is disabled), `nodejs_compat`,
observability with [Workers Issues](https://developers.cloudflare.com/workers/observability/issues/)
switched on so production failures are grouped for you, and, if you use them, an
R2 bucket for avatars and a `public/` assets directory. Set
the [session and ticket secrets](./configure.md) independently. Add optional
messaging credentials only when enabling FCM. The generated game trusts
`WEB_APP_ORIGIN` for browser requests and sockets. The `clientOrigins`
option may explicitly replace this list.

:::warning[Development baseline reset]

This pre-1.0 line starts with a fresh D1 database, game namespace and
device replica. Use a separate development environment and a new browser
profile or emulator. Keep old profiles until you have finished testing
their unsynced games with the matching build. Never apply this baseline to
a populated deployment. No data is copied or deleted automatically.

:::

You do **not** write D1 migrations. The engine owns its schema and ships them;
you apply them at deploy using the engine's `migrations_dir` and
`migrations_pattern` in the D1 binding. The per-game Durable Object schema self-applies. If you
need your own app-specific tables, that is a _separate_ D1 database with its own
migrations, never the engine's.

The [configuration guide](./configure.md) lists authentication settings and optional integrations.

## Running it locally

Run `npm run dev:server` from the game root for a local Worker with
D1, Durable Objects and email capture. Run `npm run dev` instead to start
Flutter too. See [local play](../getting-started/quickstart.md).

## Optional engine rate limits

Better Auth and email throttling run independently of these bindings.

The engine per-user rate-limits the write endpoints that are cheap to spam (game
creation, friend requests, user search and avatar uploads) using the Workers
[`ratelimit`](https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/)
binding. It is **off until you bind it, and needs no code**: the engine resolves
each limiter by a fixed binding name, so declaring the block below is the entire
setup. A limiter you do not bind is simply unlimited.

```jsonc
// wrangler.jsonc: recommended starting values
"ratelimits": [
  { "name": "EIGEN_RATE_LIMIT_AVATAR_UPLOAD",  "namespace_id": "1001", "simple": { "limit": 5,  "period": 60 } },
  { "name": "EIGEN_RATE_LIMIT_GAME_CREATE",    "namespace_id": "1002", "simple": { "limit": 10, "period": 60 } },
  { "name": "EIGEN_RATE_LIMIT_FRIEND_REQUEST", "namespace_id": "1003", "simple": { "limit": 20, "period": 60 } },
  { "name": "EIGEN_RATE_LIMIT_USER_SEARCH",    "namespace_id": "1004", "simple": { "limit": 20, "period": 10 } }
]
```

The **`name`** must match exactly; that is how the engine finds the binding. The
**`limit`/`period`** are yours to tune; the engine never reads them, the platform
enforces them, and `period` may only be `10` or `60`. Each **`namespace_id`** is
a positive integer that **must be unique within your Cloudflare account**, since
ids are account-scoped and reusing one across two Workers makes them share
counters. A limited caller gets `429` with `code: "rateLimited"` and a
`Retry-After` header. The binding is per-colo and eventually consistent: an
abuse dampener, not a hard quota.

## Deploying

Before the first deploy, bind the fresh D1 database to `GAME_DB` in
`server/wrangler.jsonc`. If needed, create it from `server/` with
`pnpm exec wrangler d1 create my-game` and set the returned database name
and ID on the existing binding. Keep its migration settings intact.

Configure the [HTTPS origin and sign-in settings](./configure.md).
For example, after setting the public Resend variables, run these commands
from the generated game root.

```bash
cd server
openssl rand -base64 32 | pnpm exec wrangler secret put BETTER_AUTH_SECRET
openssl rand -base64 32 | pnpm exec wrangler secret put SOCKET_TICKET_SECRET
pnpm exec wrangler secret put RESEND_API_KEY
cd ..
pnpm run deploy
```

For a guest-only game, omit the Resend key. Set secrets once. Rotating the authentication secret invalidates sessions.
The root command checks public settings and deployed secret names, builds
the web app, applies D1 migrations and deploys the Worker and assets.
Only games using [push](./push.md) need Firebase credentials.

### Upgrading a deployed game

1. Review the [package versions](../reference/compatibility.md) and release
   notes. Update the game dependencies and lockfiles. Regenerate the contract
   and run `pnpm run contract:check`.
2. Test against a copy of retained data. Apply pending D1 migrations before
   deploying the Worker. Durable Objects migrate on initialization and Drift
   migrates the local replica on open. Preserve unsynced moves on the device.
3. For a [new rules version](../build-a-game/versions.md), prepare the app
   release before switching the Worker. Deploy the Worker with all retained
   versions, then release the matching app. Allow a window in which older
   builds cannot create online games. Players need access to the update to
   resume creation.
4. Verify creation on the current build, resumption and replay of older games,
   and upload of a previously offline game.

If a rollout fails, keep support for every version already used by a match.
Only roll back to code that can read the migrated data and all retained games.
Otherwise ship a corrective release.

### Games in progress during a deploy

A deploy does not end anyone's game. Each game's state lives in its Durable
Object's SQLite, so new code picks up exactly where the old code stopped. The
switch itself is Cloudflare's: by default it waits up to five minutes for a
game's Durable Object to go idle before restarting it on the new code, so a
move in flight finishes on the code that started it. A player whose socket drops
in that restart reconnects and resynchronizes from the authoritative state, the
same path as any network blip.

Wrangler 4.141 and newer can change that wait with
`durable_objects.code_update_strategy` (`mode` and `max_delay`) or
`wrangler deploy --durable-objects-code-update-mode`. Leave the default unless a
fix has to reach live games immediately.

### First-deploy checklist

- Configure the Worker origin, app origin and secrets in [Configuration](./configure.md).
- Check the bot registry and apply the engine migrations to a fresh database.
- Test guest play, registration, session restoration, sign-out and a game
  socket on the target origin. Exercise each enabled provider.
- Verify your legal pages, account deletion and store configuration before distribution.

### Pilot and recovery

Use an isolated deployment with disposable accounts. Record the Worker
version, app build, rules versions, storage versions and recovery point.

- **Access.** Test guest upgrade, Google cancellation and account linking,
  email delivery with every configured sender, sign-out and session restore
  on an installed build and a mobile browser. Verify that rate limits return
  `429` and normal use resumes after the cooldown.
- **Client.** Check the launcher, splash, signed [App Links](./deep-links.md),
  large text, screen reader navigation and [push consent](./push.md) across
  restarts. Try a dropped connection during a move. Rejoin, replay and
  sync a local game after reconnecting.
- **Purchases.** In each enabled sandbox, interrupt checkout, restore on a
  second device, miss a refund webhook and check [recovery](../build-a-game/monetization.md#recover-missed-purchases-and-changes).
  Verify access at expiry and after a duplicate event.
- **Operations.** Alert on Worker errors, failed scheduled invocations and
  increasing recovery lag. Daily maintenance finishes independent passes
  before reporting a failed pass. Inspect logs for individual game failures.
  Measure CPU, storage growth, reads, writes and connected duration during
  a representative long game before choosing a replay retention policy.

Rehearse a compatible [Worker rollback](https://developers.cloudflare.com/workers/configuration/versions-and-deployments/rollbacks/)
first. Code rollback leaves stored data in place. For a data incident,
pause affected writes and scheduled processing before choosing recovery
points. [D1 Time Travel](https://developers.cloudflare.com/d1/reference/time-travel/)
and [per-game SQLite recovery](https://developers.cloudflare.com/durable-objects/api/sqlite-storage-api/#point-in-time-recovery)
are independent. Restoring a game replaces that object's state in place.
Eigen exposes no public restore endpoint.

Compare the [operator view](./configure.md#the-operator-surface-optional)
with the expected game state before repairing a projection. Check deadlines,
finish records, ratings, account deletions, sessions and grants against
their sources before resuming writes. Record any lost moves and time to
recover. Reconciliation cannot reconstruct a discarded move.

### What `/health` proves

`GET /health` returns `{"status":"ok"}` with `no-store`. It confirms routing
and Worker availability without querying D1 or waking a game object.
Use it for uptime checks. Verify sign-in, a match read and a move separately
with a test player. Keep credentials and private game data out of logs.

## Host story

With a bought domain, configure the Worker as that hostname's origin:

```jsonc
"workers_dev": false,
"preview_urls": false,
"routes": [{ "pattern": "rps.example.com", "custom_domain": true }]
```

This gives Flutter web, API, app links, legal pages, and `/download` one host;
Cloudflare provisions its DNS record and certificate. The free
`<name>.<account>.workers.dev` subdomain is useful before the custom domain is
ready. Commit `workers_dev: false` for production: changing it only in the
dashboard lets the next Wrangler deploy re-enable that second public origin.

Avatars may require a paid Cloudflare plan at real scale; FCM itself is a
no-cost Firebase product.
