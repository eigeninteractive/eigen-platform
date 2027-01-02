---

sidebar_position: 2
title: Configuration
description: Configure game origins, Better Auth, Google, email delivery and optional integrations.
---

# Configuration

## The Worker

Each game runs its own Better Auth instance in the same Worker and D1
database as the engine registry. Durable Objects still own game state.

The generated root `dev` command writes random secrets to the ignored
`server/.dev.vars` and starts an in-memory email inbox on loopback. Keep
production secrets in Cloudflare. Use `wrangler secret put NAME` from
`server/` for each secret. Never put them in Flutter assets or Wrangler vars.

| Setting                                      | Where      | Purpose                                          |
| -------------------------------------------- | ---------- | ------------------------------------------------ |
| `BETTER_AUTH_URL`                            | Worker var | Canonical API origin, HTTPS in production        |
| `WEB_APP_ORIGIN`                             | Worker var | Exact trusted browser origin                     |
| `BETTER_AUTH_SECRET`                         | Secret     | Random session secret of at least 32 characters  |
| `SOCKET_TICKET_SECRET`                       | Secret     | Separate random secret of at least 32 characters |
| `GOOGLE_CLIENT_ID`                           | Worker var | Google OAuth web client ID                       |
| `GOOGLE_CLIENT_SECRET`                       | Secret     | Corresponding OAuth secret                       |
| `EMAIL_SENDER`                               | Worker var | `resend`, `ses`, or empty to disable email       |
| `EMAIL_FROM`                                 | Worker var | Verified sender address                          |
| `RESEND_API_KEY`                             | Secret     | Resend only                                      |
| `AWS_REGION`                                 | Worker var | SES region                                       |
| `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` | Secrets    | SES credentials scoped to sending mail           |
| `BOT_SIGNING_SECRET`                         | Secret     | External bots only                               |
| `OPS_TOKEN`                                  | Secret     | Optional operator API                            |

Guest play is always available and requires an explicit choice. Add Google,
email OTP or both for registered accounts. Keep public Worker values in
`server/wrangler.jsonc` under `vars`. The [app settings](#the-app) must
match. The root deploy command checks origins, provider settings and deployed
secret names before building.

### Google

Register the web client redirect URI `https://your-game.example/api/auth/callback/google`.
For local OAuth, register `http://localhost:8787/api/auth/callback/google`
with the port from your local `BETTER_AUTH_URL`. Add the Google credentials
to `server/.dev.vars`. For Android,
register the package and signing certificate for each build you test,
including the Play app signing certificate for Play-distributed builds.
Google accounts outside Gmail or verified Workspace need
email OTP to establish mailbox ownership. Enable email if you want those
players to be able to register.

### Email

Use one sender per deployment. For SES, set `AWS_REGION` in the Worker.
Verify the domain in Resend, or verify
the SES identity in the selected AWS region and request production access
before sending to arbitrary addresses. Use the same sign-in screen with
either provider. Delivery failures never switch providers or expose codes
in the API. The `local` sender requires the development launcher and a
loopback Worker. Do not expose the inbox through a tunnel.

## The app

Android and web both compile the public values in `app/app-config.json`.
Here is a guest-only deployment.

```json
{
	"API_BASE_URL": "https://game.example.com",
	"APP_HOST": "game.example.com",
	"GOOGLE_CLIENT_ID": "",
	"EMAIL_OTP_ENABLED": false,
	"FIREBASE_ANALYTICS_ENABLED": false,
	"FIREBASE_CRASHLYTICS_ENABLED": false,
	"FIREBASE_PUSH_ENABLED": false,
	"FIREBASE_VAPID_KEY": ""
}
```

- `API_BASE_URL` must match `BETTER_AUTH_URL` and `WEB_APP_ORIGIN`.
  `APP_HOST` is the hostname for links, without a scheme.
- For Google, set `GOOGLE_CLIENT_ID` to the same public web client ID as the Worker.
- For email codes, set `EMAIL_OTP_ENABLED` to `true` and configure a Worker sender.
  Switching between Resend and SES requires only a Worker change.

Rebuild the app after changing sign-in options. The Worker independently
enforces each method. Never include provider secrets in the app.

### Local development

`dev` and `dev:android` override the API origin and both sign-in settings
for the local build. They read `GOOGLE_CLIENT_ID` and `EMAIL_SENDER` from
`server/.dev.vars`. The default sender is `local`. Set `EMAIL_SENDER=`
and leave the Google ID empty to test guest-only play. Restart the launcher
after changing these settings.

### Optional Firebase services

See [push notifications](./push.md) for the optional Firebase integration,
including `FIREBASE_VAPID_KEY`. Firebase credentials never authorize a player.

## Avatars (optional)

Avatars are opt-in R2, and uploads go **through the Worker** because R2 has no
per-user access control: a raw-binary `PUT /api/engine/me/avatar`
(type- and size-validated) stores the image under key = uid, and a public
`GET /avatars/:uid` serves it with a long immutable cache. The stored
`avatar_url` carries a `?v=<ts>` cache-buster, since the key is overwritten on
re-upload, which is also what makes the client's cached images refresh with no
manual invalidation.

An optional `avatars.publicBaseUrl` points the URL straight at a bucket custom
domain, bypassing the Worker for reads. The whole "serve from the bucket" flip is
a config value, not a code change. The default worker-served path is the only one
that works on a zoneless `workers.dev` deploy.

On the client, every avatar routes through `PlayerAvatar`, which resolves a
relative URL against the API origin, so both setups work with no app change.
`cached_network_image` has no package-managed disk cache in a browser; the
browser's HTTP cache honors the Worker's immutable response, and the versioned
URL makes an upload a new cache entry.

## Generated artifacts

Two, both engine-owned. You consume them; you never author them:

- **D1 migrations** ship inside `@eigeninteractive/server` and are applied with
  `wrangler d1 migrations apply`, **never at runtime**. The **Durable Object
  SQLite schema self-applies** on activation (`blockConcurrencyWhile`), which is
  what lets a finished game woken years later migrate itself before serving
  anything.
- **`openapi.json`** is emitted from the engine's route definitions. The typed
  Dart client is generated from it, committed, and published to pub.dev as
  `eigen_api` at the engine's version, so an app consumes it as an ordinary
  dependency rather than regenerating it from a copied spec.

The wire loop is a **standing rule, not a suggestion**: a shape the generated
client consumes badly gets fixed in the server's schemas and regenerated, never
patched around in Dart. Re-emit `openapi.json` and rerun the client generator
**in the same change**, because the two repos have no other coupling that would
catch the drift.

:::note[Unknown engine enum values]

Generated Dart transport enums decode a new wire member as
`unknownDefaultOpenApi`, allowing the app to show its update-required state
instead of crashing during response decoding. The fallback is read-only; never
send it back to a route.

:::

## The operator surface (optional)

Set `OPS_TOKEN` with `wrangler secret put OPS_TOKEN` to enable `/api/ops`. It
authenticates with that secret alone — an operator is not a player and holds no
account — and every route answers `404` while the secret is unset, so a deployment
that never sets one has nothing to probe.

Operator responses are private and uncached. Keep the token out of client
builds. Games with commerce enabled can also [inspect overdue work](../build-a-game/monetization.md#recover-missed-purchases-and-changes).

To inspect or repair one game, set `GAME_ID` and use the Worker origin:

```bash
# What the Durable Object holds, and what D1 believes, side by side.
curl -H "Authorization: Bearer $OPS_TOKEN" \
  "https://your-worker/api/ops/games/$GAME_ID"

# Rewrite D1's copy from the object, and retry a finish whose apply never landed.
curl -X POST -H "Authorization: Bearer $OPS_TOKEN" \
  "https://your-worker/api/ops/games/$GAME_ID/reconcile"
```

`reconcile` is idempotent and safe on a healthy game, which matters because the
reason to run it is usually a suspicion rather than a diagnosis. It reports what it
found: `finishRepoked` means a finished game's rating deltas had never been written
and now are; `alarmRearmed` means the armed deadline disagreed with committed state.
`initialized: false` means the object holds no committed state, so D1's row is the
only truth there is and there was nothing to reconcile against.

You should rarely need it. The daily cron already sweeps for the same divergence —
active games long past their deadline, and non-terminal games D1 has not heard from
in a week — and repairs them the same way. This is the entry point for a specific
game you are looking at now.

`inspect` deliberately returns the **unseated** view of the game, exactly what a
spectator sees. It carries no observation data, so it cannot become a cheating
channel for a live game no matter who holds the secret.

These routes are not in the OpenAPI document and not in the generated clients. A
player's app has no business knowing they exist.

## Registering bots

For deployment, insert one D1 row per [bot](../build-a-game/bots.md).

```sql
-- an engine bot: the brain ships in the game module as
-- GameRules.botActions['easy_ai']; no webhook, no key material.
INSERT INTO bots (id, username, display_name, type, schema_version, rated_eligible, config, created_at)
VALUES (lower(hex(randomblob(16))), 'easy_ai', 'Easy AI', 'engine', 1, 0, '{}', unixepoch() * 1000);

-- an external bot: hosted elsewhere, woken over HTTPS.
INSERT INTO bots (id, username, display_name, type, schema_version, webhook_url, rated_eligible, config, created_at)
VALUES (lower(hex(randomblob(16))), 'hard_ai', 'Hard AI', 'external', 1,
        'https://my-bot.example/wake', 1, '{}', unixepoch() * 1000);

-- a local bot: the brain ships only in the app, as the Dart local unit's
-- botActions['practice_ai']. The server never dispatches it, so it can be
-- seated in an on-device game and nowhere else.
INSERT INTO bots (id, username, display_name, type, schema_version, rated_eligible, config, created_at)
VALUES (lower(hex(randomblob(16))), 'practice_ai', 'Practice AI', 'local', 1, 0, '{}', unixepoch() * 1000);
```

The solo picker needs a registry row and a matching Dart implementation.
An `engine` bot with the same username in both implementations can play
on the server and [on the device](../build-a-game/offline-play.md).

`type` is CHECK-enforced against the transport it implies: an `external` bot
must carry a `webhook_url`, an `engine` bot must not. `schema_version` is the
highest game schema the bot supports; seating refuses a bot below the game's
version, mirroring the human join gate. `rated_eligible` is required for a rated
game. `config` is **public read-only reference data** consumed by the
`botSeatable` hook and the client's pickers, so never put a secret in it.

For external bots only, give the operator a derived key from
`await deriveBotKey(BOT_SIGNING_SECRET, botId)` from `@eigeninteractive/server`, or the
[`openssl` one-liner](../how-it-works/bots.md#external-bot-hmac), and never the
master secret.
