# @eigeninteractive/server

## 0.18.0

### Minor Changes

- [#223](https://github.com/eigeninteractive/eigen-platform/pull/223) [`224c347`](https://github.com/eigeninteractive/eigen-platform/commit/224c347d4a5fc3ec24dca2864b43ec81cec3fa1b) Thanks [@seenu-k](https://github.com/seenu-k)! - Start each game with a single D1 and Durable Object schema. Use new development storage when adopting this release. Fixture authors can record every seat with a bot. Set visiblePending on action fixtures when the acting player sees only some of the required seats.
  
  Use the scaffold's hourly commerce cron alongside daily maintenance. Failed daily maintenance passes report a failed scheduled invocation after independent work finishes. Operator responses disable caching. Authenticated webhooks and hosted checkouts now persist follow-up work in D1. Stripe, Razorpay and Play recover missed changes through provider APIs. Custom adapters should split webhook authentication from resolution, replace batch reconciliation with individual refreshes and provide recovery feeds where available. Play refunds without revocation keep access.
  
  The local launcher uses the loopback port from `BETTER_AUTH_URL`. Generate pull request checks separately from automatic Play uploads. Run `add workflows` followed by `add play-release` when ready to ship. Configure push, Analytics and Crashlytics independently, all disabled by default.
  
  Scaffolded projects require branding.json for Flutter, Android and the Worker. Doctor and deploy check it before continuing. Use eigen assets generate, check and screenshots to maintain artwork and capture fixed positions. Enable the site for /support alongside the legal pages. Add plain-text privacy disclosures with site.legal.dataPractices. Add /support to Wrangler's Worker-first routes and the Workbox navigation denylist in existing games. Check local Android links with eigen dev doctor --links.
  
  Use Hono 5 with Zod OpenAPI 1.8 and OpenSkill 5.2. Game and commerce request limits cover the collection and its subpaths once. Teammates must return the same placement. The kernel’s displayRating now accepts a Rating object and uses OpenSkill’s ordinal estimate with the same point scale. The standard Clack organization prompt shows the game suffix in the question. The testkit loads TypeScript contracts with tsx 4.23.18.
  
  Configure the Worker once with createEngine and export its worker and GameDO. Use createTestEngine from server/testing in local test workers. Import custom payment provider contracts from server/commerce-kit and schema inspection from rules/schema. Timing defaults to untimed, rating to unrated and bot compatibility to unrestricted. Set expected.clientValid in shared fixtures when only full state reveals an illegal move.

### Patch Changes

- Updated dependencies [[`224c347`](https://github.com/eigeninteractive/eigen-platform/commit/224c347d4a5fc3ec24dca2864b43ec81cec3fa1b)]:
  - @eigeninteractive/kernel@0.18.0
  - @eigeninteractive/rules@0.18.0

## 0.17.0

### Minor Changes

- [#213](https://github.com/eigeninteractive/eigen-platform/pull/213) [`dcd720a`](https://github.com/eigeninteractive/eigen-platform/commit/dcd720aa094b715af76a26ed46a2e91f6bf34b13) Thanks [@seenu-k](https://github.com/seenu-k)! - Declare optional account preferences on the game module and sync per-field edits across devices. Apply the new D1 migration before deploying the Worker.
  
  Record private views and seeded bot replies with `transcriptFixtureCase`. Use `writeTwinFixture` in place of `writeRngFixture` for all fixture kinds. The starter board now demonstrates results and replay.

### Patch Changes

- Updated dependencies [[`dcd720a`](https://github.com/eigeninteractive/eigen-platform/commit/dcd720aa094b715af76a26ed46a2e91f6bf34b13)]:
  - @eigeninteractive/kernel@0.17.0
  - @eigeninteractive/rules@0.17.0

## 0.16.1

### Patch Changes

- [#211](https://github.com/eigeninteractive/eigen-platform/pull/211) [`c90e12f`](https://github.com/eigeninteractive/eigen-platform/commit/c90e12f113b60779221e46c0b940096044bf78b7) Thanks [@seenu-k](https://github.com/seenu-k)! - Recover a committed multiplayer or solo game when its creator retries the same request after a rules upgrade. New games still require the latest rules. Validate a single seat limit against the other default.
  
  Accept strongly typed rules directly in kernel scenarios and reject missing rules versions when exporting a game contract.
- Updated dependencies [[`c90e12f`](https://github.com/eigeninteractive/eigen-platform/commit/c90e12f113b60779221e46c0b940096044bf78b7)]:
  - @eigeninteractive/kernel@0.16.1
  - @eigeninteractive/rules@0.16.1

## 0.16.0

### Minor Changes

- [#209](https://github.com/eigeninteractive/eigen-platform/pull/209) [`2b3d48b`](https://github.com/eigeninteractive/eigen-platform/commit/2b3d48b5bc1baf23686de94aa6ce6569411978e0) Thanks [@seenu-k](https://github.com/seenu-k)! - Return `next` or `outcome` from each state transition. Use `turn`, `collect`, `open` and `continueWith` for required moves, simultaneous answers and optional claims. Collections preserve their deadline across submissions and can run independent player banks. Read `data.type` in `applyLifecycle` and `data.expired` on timeout. Game summaries expose only the caller's outstanding response. Regenerate the client and update local rules together.
  
  Keep playerLimits, timingOptions, ratingPool and botSeatable as functions on both platforms. Regenerate Dart payloads to use the typed board context for each rules version. Use the shared timingOptions fixture to compare clock modes and bounds.
  
  Page frame history using latestVersion and finalize replays only after finish delivery. Repair delayed rosters independently, retry interrupted finishes and recheck inactivity before cleanup. Apply the D1 migration before deploying.
  
  Use a discriminated union for tagged actions. Import only Worker configuration and adapters from the server entry point. Low-level D1 writers, object messages and the unused analysis commerce vocabulary have been removed from the public API. Generated projects pin the CLI that supplies development and deployment commands.

### Patch Changes

- Updated dependencies [[`2b3d48b`](https://github.com/eigeninteractive/eigen-platform/commit/2b3d48b5bc1baf23686de94aa6ce6569411978e0)]:
  - @eigeninteractive/rules@0.16.0
  - @eigeninteractive/kernel@0.16.0

## 0.15.1

### Patch Changes

- [#205](https://github.com/eigeninteractive/eigen-platform/pull/205) [`d363ce1`](https://github.com/eigeninteractive/eigen-platform/commit/d363ce18bde8fa54b05ef78d3c05c7f3fe6a8825) Thanks [@seenu-k](https://github.com/seenu-k)! - Separate browser and native credentials, limit repeated email verification attempts across resends, and harden browser headers and offline navigation.
- Updated dependencies []:
  - @eigeninteractive/kernel@0.15.1
  - @eigeninteractive/rules@0.15.1

## 0.15.0

### Minor Changes

- [#197](https://github.com/eigeninteractive/eigen-platform/pull/197) [`02e9609`](https://github.com/eigeninteractive/eigen-platform/commit/02e9609ac52cd8b87196f91aa026d919b089c68c) Thanks [@seenu-k](https://github.com/seenu-k)! - Use Better Auth for explicit guest sign-in, Google and email OTP. This breaking release requires a fresh database and matching app shell. Generated games include a credential-free local launcher, practice bot and development inbox. Firebase becomes optional for notifications and telemetry.

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/kernel@0.15.0
  - @eigeninteractive/rules@0.15.0

## 0.14.2

### Patch Changes

- [#192](https://github.com/eigeninteractive/eigen-platform/pull/192) [`91fd041`](https://github.com/eigeninteractive/eigen-platform/commit/91fd041e09fd63de8c0ef5482e225d080e5959fd) Thanks [@seenu-k](https://github.com/seenu-k)! - Update OpenSkill and the HTTP validation dependencies. New games use TypeScript 7.1, Biome 2.6.12 and the Material 3 Expressive score style.
- Updated dependencies [[`91fd041`](https://github.com/eigeninteractive/eigen-platform/commit/91fd041e09fd63de8c0ef5482e225d080e5959fd)]:
  - @eigeninteractive/kernel@0.14.2
  - @eigeninteractive/rules@0.14.2

## 0.14.1

### Patch Changes

- [#180](https://github.com/eigeninteractive/eigen-platform/pull/180) [`6d3472f`](https://github.com/eigeninteractive/eigen-platform/commit/6d3472f66672a7de977def33b943da5b945bc459) Thanks [@seenu-k](https://github.com/seenu-k)! - Update Hono and JOSE, align the Drizzle runtime and migration generator at RC6, and select the sfc32 random stream explicitly so server games replay identically on Dart.
- Updated dependencies [[`6d3472f`](https://github.com/eigeninteractive/eigen-platform/commit/6d3472f66672a7de977def33b943da5b945bc459)]:
  - @eigeninteractive/kernel@0.14.1
  - @eigeninteractive/rules@0.14.1

## 0.14.0

### Minor Changes

- [#163](https://github.com/eigeninteractive/eigen-platform/pull/163) [`2986c1b`](https://github.com/eigeninteractive/eigen-platform/commit/2986c1b81e4a6e6d5174e932084c026abd1ced2e) Thanks [@seenu-k](https://github.com/seenu-k)! - Fix first-time Stripe subscription checkout, bind purchase claims to the owning account, and close expired one-time checkouts. Scope Stripe retry keys to the player and preserve fragments in return URLs.
  
  Keep refunded one-time purchases revoked across subsequent claims and repairs. Retry Google Play acknowledgment when the API returns an empty error response.
  
  Keep canceled Play subscriptions active through their paid period. Require a verified Eigen account or an owned linked transaction for Play claims, and reject Stripe subscriptions with multiple items or units.
  
  Refuse a new hosted checkout for a non-repeatable offer already bought on any storefront.
  
  Identify Google Play transactions by digest and encrypt the credentials needed for reconciliation. The Play adapter now takes a separate `purchaseTokenKey` Worker secret.
  
  Read Stripe subscriptions through one pinned API version. Both Stripe and Play require a verified period end before granting subscription access.
  
  Back off repeated reconciliation failures to daily retries, with diagnostics available to operators.
  
  Reserve hosted checkout atomically before contacting a provider. Hosted adapters now receive an authorization deadline and may opt into replay when the provider guarantees idempotency.

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/kernel@0.14.0
  - @eigeninteractive/rules@0.14.0

## 0.13.0

### Minor Changes

- [#157](https://github.com/eigeninteractive/eigen-platform/pull/157) [`f8820e7`](https://github.com/eigeninteractive/eigen-platform/commit/f8820e7bc5dd4bb62168fc17ea4bdcef4f9829ca) Thanks [@seenu-k](https://github.com/seenu-k)! - Adopt Drizzle ORM and Kit 1.0.0-rc.5 with fresh D1 and SQLite Durable Object migration baselines. Use table-level snake-case naming and explicit primary-key nullability. Wrangler and the scaffolder consume the nested D1 migrations directly; disposable development databases must be recreated, with no legacy migration adapter.

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/kernel@0.13.0
  - @eigeninteractive/rules@0.13.0

## 0.12.2

### Patch Changes

- [#155](https://github.com/eigeninteractive/eigen-platform/pull/155) [`69cbaa2`](https://github.com/eigeninteractive/eigen-platform/commit/69cbaa255988dc139980c156b6c65ef17412bc77) Thanks [@seenu-k](https://github.com/seenu-k)! - Update jose and validate Google Pub/Sub private claims from the verified JWT payload without weakening runtime checks. Move server and scaffold compilation to TypeScript 7 with the repaired tsdown declaration generator, update Cloudflare tooling, and regenerate Worker types.
  
  Generated apps use Flutter 3.47.9 / Dart 3.13.7, including certificate-store security fixes and the workspace native-assets test fix. Keep scaffold dependencies and Biome configuration aligned with the platform's validated toolchain.
- Updated dependencies []:
  - @eigeninteractive/kernel@0.12.2
  - @eigeninteractive/rules@0.12.2

## 0.12.1

### Patch Changes

- [#147](https://github.com/eigeninteractive/eigen-platform/pull/147) [`9ccdb0e`](https://github.com/eigeninteractive/eigen-platform/commit/9ccdb0ee5d64b85f6a32a1d02b488f70bc8a5bbe) Thanks [@seenu-k](https://github.com/seenu-k)! - Return complete sessions projected for the authenticated recipient on every accepted command, including starts and offline bot transitions. Preserve outcomes on rating transitions so HTTP, socket and cold reads agree at the same sequence. Remove the redundant solo-start read.
  
  Update scaffold dependencies, use Workbox's supported Node build API without the vulnerable CLI watcher dependency, and let Pub resolve the Firebase Core version compatible with the selected adapter.

- [#147](https://github.com/eigeninteractive/eigen-platform/pull/147) [`9ccdb0e`](https://github.com/eigeninteractive/eigen-platform/commit/9ccdb0ee5d64b85f6a32a1d02b488f70bc8a5bbe) Thanks [@seenu-k](https://github.com/seenu-k)! - Use typed Drizzle predicates, aggregates, and subqueries for user search, relationship sync, revision guards, and commercial quota allocation. Keep quota checks and slot allocation inside the same database statement and batch transaction.
- Updated dependencies []:
  - @eigeninteractive/kernel@0.12.1
  - @eigeninteractive/rules@0.12.1

## 0.12.0

### Patch Changes

- [#134](https://github.com/eigeninteractive/eigen-platform/pull/134) [`eb353c6`](https://github.com/eigeninteractive/eigen-platform/commit/eb353c682df66e975ab745c55c8e9803b6518ebc) Thanks [@seenu-k](https://github.com/seenu-k)! - Move the test toolchain to Vitest 5. `@eigeninteractive/testkit` now peers on `vitest` `^5.0.0`, so a game upgrading it upgrades Vitest in the same step, and the Workers Vitest integration is `@cloudflare/vitest-plugin`, the new name for `@cloudflare/vitest-pool-workers`.
  
  Raise dependency floors to the October releases: `zod` 4.6.6, which checks array, set and map size limits before parsing their elements, plus `hono` 4.13.13 and `drizzle-orm` 0.45.4 in the server, and `@clack/core` 1.5.1 and `@clack/prompts` 1.8.1 in the scaffolder.
  
  A scaffolded game now pins Biome 2.5.15 with `noFloatingPromises` and `noMisusedPromises` turned on, requires Wrangler 4.149, Vitest 5 and Zod 4.6.6, enables Workers Issues in its `wrangler.jsonc`, adds `firebase_core` 4.15.0 to the app, and its release workflow uses `actions/setup-java@v6`, matching the other actions it tracks by major version.
- Updated dependencies []:
  - @eigeninteractive/kernel@0.12.0
  - @eigeninteractive/rules@0.12.0

## 0.11.0

### Minor Changes

- [#122](https://github.com/eigeninteractive/eigen-platform/pull/122) [`01c39a4`](https://github.com/eigeninteractive/eigen-platform/commit/01c39a4bd877d63acc4b554b031eb028eeee7ee3) Thanks [@seenu-k](https://github.com/seenu-k)! - **Breaking:** the D1 migration is rewritten in place to add
  `commerce_transactions.observed_at` and `revision`. Recreate the database; do
  not migrate an existing one onto the new tag.
  
  **Breaking:** a Play one-time purchase's transaction identity is now its
  purchase token rather than its order id, and it is read from `productsv2` by
  token alone, so Play rather than the claim says which product was bought. A
  pending purchase has no order id yet, so the old identity recorded it twice.
  
  **Breaking:** `CommerceProvider.verifyWebhook` may resolve `null` for an
  authentic notification about no purchase, and `VerifiedCommerceEvent.accountId`
  is optional. The ledger attributes an event that names no account through the
  transaction it already holds, or the one the purchase replaced, and otherwise
  accepts it without recording anything, leaving the player's own claim to
  attribute it.
  
  **Fixed:** a refunded Play one-time purchase is revoked. Its voided
  notification was read as a subscription, so a refunded player kept what they
  bought. A full refund now revokes it even while Play still reads it as
  purchased, and a partial refund once nothing is left to refund. Play Console
  test notifications are accepted instead of failing with 502.
  
  **Fixed:** a purchase that replaced another — Play's `linkedPurchaseToken`, on
  every plan change and resubscription — ends the replaced transaction and
  revokes its grants, so a downgrade no longer keeps what only the old plan
  granted until the sweep reads the old token. A purchase naming no account
  cannot take over a subscription another account holds.
  `VerifiedCommerceTransaction.replacesProviderTransactionId` carries it.
  
  **Fixed:** two verifications of one purchase that race can no longer leave the
  earlier provider answer recorded. A write lands only over an older observation,
  the grants batched with it are guarded on the row's revision, and an
  acknowledgement recorded meanwhile is never undone. `recordVerifiedTransaction`
  and `recordVerifiedEvent` take an optional `observedAt`.
  
  **Fixed:** Razorpay accepts a one-time payment only for exactly the configured
  `amounts` entry of the offer its notes name, since a payer can write any notes
  through Razorpay Checkout; and accepts a payment or subscription claim only for
  the account its notes name, where a missing note used to let anyone claim it.
  
  **Fixed:** every authentic provider notification is answered 2xx. One about
  no purchase resolves to nothing to record instead of failing with 502: a
  Razorpay payment that names no Eigen offer — each subscription renewal's
  `payment.captured` is one, and failing it got the webhook disabled after a
  day — a Razorpay event about neither a subscription nor a payment, a Stripe
  event beyond the lifecycle ones, and a Play notification of a kind the adapter
  does not read. Razorpay and Stripe events that name no account are left to the
  ledger to attribute, as Play's already were.
  
  **Fixed:** Razorpay events are deduplicated by Razorpay's
  `x-razorpay-event-id`. The identity derived from the subscription and its state
  made every renewal after the first look like a redelivery of it, so it was
  dropped.
  
  **Fixed:** a claim for a purchase made by another account, or a Razorpay
  payment that names no offer, answers 409 rather than 502.
  
  A refund or expiry for a product the catalog no longer sells is applied to the
  transaction already recorded instead of being refused.
  
  New: `CommerceProvider.validateReference` checks each catalog reference at
  `createEngine`. The Play adapter requires `productId:basePlanId` for a
  subscription and a bare product id for a one-time product, the Stripe adapter
  refuses a Product id, and the Razorpay adapter requires a `plan_` id for a
  subscription and an `amounts` entry for a one-time offer.
  
  New: `ProviderRefusal`, from `@eigeninteractive/server/commerce-kit`, marks a
  provider answer that will never be accepted, such as a Play purchase of several
  products. A claim answers 409 rather than 502, and a notification is accepted
  and logged rather than resent for days. The fake provider in
  `@eigeninteractive/server/testing` takes `refusal`, `replaces`, an optional
  webhook `accountId`, and `ignore: true`.
  
  **Breaking:** the Google Play adapter reads a Real-time Developer Notification
  only when its Pub/Sub push token verifies: signed by Google, minted for the URL
  the notification arrived at, and naming the adapter's `serviceAccountEmail`.
  Anything else is refused before Play is called. Turn on authentication on the
  push subscription and have it deliver as the same service account; an
  unauthenticated subscription's notifications now fail.
  
  **Fixed:** a refunded Stripe one-time purchase is revoked. A refund changes the
  payment's charge, never the Checkout Session, so a refunded player kept what
  they bought. A session is now read with its charge and revoked once it is fully
  refunded or a dispute over it is lost, and `charge.refunded` and
  `charge.dispute.closed` find the session they paid for. Add both events to the
  Stripe webhook endpoint.

- [#122](https://github.com/eigeninteractive/eigen-platform/pull/122) [`01c39a4`](https://github.com/eigeninteractive/eigen-platform/commit/01c39a4bd877d63acc4b554b031eb028eeee7ee3) Thanks [@seenu-k](https://github.com/seenu-k)! - **Breaking:** a Google Play subscription is referenced by base plan,
  `productId:basePlanId`, rather than by product id. Update each Play
  subscription offer's `providerReferences.google_play`;
  `googlePlaySubscriptionReference(productId, basePlanId)` builds one. One-time
  products keep their product id.
  
  Monthly and yearly are two base plans of one Play product, so the product id
  could not sell them as two offers. The adapter reads the plan from the line item
  serving now. A deferred plan change issues a new token that serves the old plan
  until renewal and then swaps its line item; the transaction follows that swap
  rather than refusing it. A purchase serving
  several line items at once (add-on subscriptions) is refused rather than
  granting only its first item. The adapter now tells a subscription from a
  one-time product by the reference's shape, so the device no longer has to send
  `kind: "subscription"` with its evidence, which `PlayPurchaseGateway` never
  did.
  
  A claim's `offerKey` now steers verification only: the offer recorded is the
  one the provider verifies. Play's on-device purchase names a subscription's
  product but never its base plan, so a device restoring a purchase cannot know
  which offer to claim, and a strict match refused paying players.
  
  **Fixed:** Play subscriptions are acknowledged at
  `purchases/subscriptions/{productId}/tokens/{token}:acknowledge`. The adapter
  posted to `subscriptionsv2`, which has no acknowledge method, so every Play
  subscription failed acknowledgement and would have been refunded after three
  days.
  
  A subscription that changes plan in place, through a Play deferred replacement
  or a Stripe Billing Portal switch, now moves its transaction to the new offer
  and revokes whatever only the old offer granted. Both used to be refused as a
  change of product identity, leaving the row stalled.
  
  The access snapshot no longer lists an entitlement the catalog no longer
  defines. It already granted nothing.

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/kernel@0.11.0
  - @eigeninteractive/rules@0.11.0

## 0.10.0

### Minor Changes

- [#102](https://github.com/eigeninteractive/eigen-platform/pull/102) [`8b88a30`](https://github.com/eigeninteractive/eigen-platform/commit/8b88a30eb9bd88cc23e2f6516a2940a0670069fd) Thanks [@seenu-k](https://github.com/seenu-k)! - **Breaking.** A device now keeps a replica of its account and refreshes it with one request (decision 0013).
  
  `GET /api/engine/me/sync` returns the caller's profile, ratings, friends, pending requests, and every game still in play, whole; and their finished games incrementally, ordered by the sequence a finish is given when it commits, with the identities of everyone seated. Without `finishedAfter` it returns the newest page of history instead, the account's highest cursor, and a `historyFloor`, from which `GET /api/engine/me/games/finished` pages older history.
  
  Removed, because the sync replaces them: `GET /games/mine`, `GET /me/ratings`, `GET /me/rating-history`, `GET /friends`, and `GET /friends/requests`. `PUT /me/username`, `PUT /me/display-name`, and `PUT /me/avatar` now answer with the whole `Profile`.
  
  `GameSummary` carries `seq`, the game's revision, the same counter a `Session` carries. Every D1 mirror write now names the commit it mirrors and lands only when the row is not already newer, so a retried older write no longer overwrites a newer summary or roster. D1 gains `games.seq` and a `game_finishes` table whose AUTOINCREMENT `seq` is the history sync cursor, and no longer carries the rating-history index nothing reads any more.
  
  Migrating: the migrations collapse to a single `0000` baseline that creates the schema as it now stands, so recreate the database rather than migrating onto it — the tags a database may already have applied no longer exist. Pre-1.0 the schema is rewritten in place rather than accumulating a step per change. A client that listed games, ratings, or friends through the removed routes reads them from `syncAccount` instead.

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/kernel@0.10.0
  - @eigeninteractive/rules@0.10.0

## 0.9.0

### Minor Changes

- [#96](https://github.com/eigeninteractive/eigen-platform/pull/96) [`2f2e731`](https://github.com/eigeninteractive/eigen-platform/commit/2f2e7311621443f2f94ca1655e102ea7e6d80155) Thanks [@seenu-k](https://github.com/seenu-k)! - **Breaking:** `bot.use` always names a tier, and a grant covers only the tier
  it names. A catalog granting a plain `{ kind: "bot.use" }` now fails at
  `createEngine`.
  
  The plain grant meant "every bot", and it was the grant a free profile reached
  for to keep ordinary bots free, so it quietly covered every paid tier as well.
  Every bot now belongs to exactly one tier: its `botTiers` entry, or `standard`,
  exported as `DEFAULT_BOT_TIER`. To migrate, grant
  `{ kind: "bot.use", tier: "standard" }` wherever you granted
  `{ kind: "bot.use" }`, and name each paid tier in the entitlements that should
  include it. `analysis.use` matches its type exactly in the same way, so an
  untyped grant now covers untyped analysis only.
  
  `GET /bots` publishes each bot's `tier`, so a picker can mark a paid opponent
  before a player chooses it rather than after the server refuses the seat. It is
  resolved by the same function the seating routes enforce with, so what is
  published and what is enforced cannot drift apart. A `local` bot is always
  `standard`, whatever `botTiers` says: its brain ships only in the app and the
  server never seats it, so a paid tier on it would advertise a price nothing
  collects.

### Patch Changes

- [#96](https://github.com/eigeninteractive/eigen-platform/pull/96) [`2f2e731`](https://github.com/eigeninteractive/eigen-platform/commit/2f2e7311621443f2f94ca1655e102ea7e6d80155) Thanks [@seenu-k](https://github.com/seenu-k)! - Offline play is now outside commerce on purpose rather than by omission. A
  local game is played entirely on the device — no server turn, no dispatch, no
  alarm, no seat held open — so nothing about it was sold and nothing about it is
  charged. That was already true of `game.create.success` and `bot.game.success`,
  and two places disagreed.
  
  `games.openCreated` counted every live game the account created, local ones
  included, while the authoritative capacity slot is reserved only by an online
  create. An imported game the player was still part-way through therefore spent
  a concurrent allowance that nothing was holding, and that finishing it would
  then have had to release. The count now excludes the exempt origin, so what is
  displayed and what is enforced describe the same set.
  
  Replaying a finished local game was gated on `replay.read` and on viewer-owned
  content, so a deployment selling either could refuse a player the frames of a
  game they played on their own phone — while `GET /games/{gameId}/local` handed
  the same caller the whole transcript ungated. The replay gate now exempts the
  local origin. `contentForCreate` still runs for a local game and its result is
  still recorded: the row says which variant the transcript was produced under,
  as a record and never as a gate.
  
  `app.access` is unchanged and still applies to every route, local import
  included: it gates reaching the server at all rather than playing.
  
  A consequence worth stating for a paid catalog, because the engine cannot
  enforce it: a `bot.use` tier only binds where the server seats the bot. Server
  seating requires a turn deadline, so untimed play always happens on the device,
  where a brain in the client bundle runs with no network and there is no request
  to refuse. Keep a paid bot's brain off the device and it is timed-only by
  construction.
- Updated dependencies []:
  - @eigeninteractive/kernel@0.9.0
  - @eigeninteractive/rules@0.9.0

## 0.8.0

### Minor Changes

- [#86](https://github.com/eigeninteractive/eigen-platform/pull/86) [`3dc7a3b`](https://github.com/eigeninteractive/eigen-platform/commit/3dc7a3b4a2792669924eccdd46f2e969924b3874) Thanks [@seenu-k](https://github.com/seenu-k)! - Add the three commerce provider adapters: Google Play Billing for Android, and
  Stripe and Razorpay for the web.
  
  Each is its own entry point — `@eigeninteractive/server/commerce/stripe`,
  `/razorpay`, `/google-play` — and none is re-exported from the barrel, so a
  game that sells nothing carries no storefront code and a game that sells
  through one carries only that one. They are entry points rather than separate
  packages because they have no dependencies of their own: splitting them out
  bought nothing at install time and cost a peer-dependency lockstep on every
  change to `CommerceProvider`.
  
  `@eigeninteractive/server` also gains a `./commerce-kit` entry point carrying
  the primitives every adapter needs on Workers: an HMAC, a constant-time hex
  comparison, and a JSON call whose failures name the provider without quoting
  the credential that failed with it.

- [#86](https://github.com/eigeninteractive/eigen-platform/pull/86) [`3dc7a3b`](https://github.com/eigeninteractive/eigen-platform/commit/3dc7a3b4a2792669924eccdd46f2e969924b3874) Thanks [@seenu-k](https://github.com/seenu-k)! - `GET /commerce/catalog` takes an optional `provider` query naming the
  storefronts the caller can actually buy through, comma-separated. Only those
  adapters are asked for prices, and only their products are listed; an offer
  sold through none of them is still listed, with nothing to buy it by. Omitting
  it asks every registered storefront, as before.
  
  Without this, a client's first store screen made the Worker call every
  configured payment API — a round trip each to Stripe and Razorpay for an
  Android build that can render neither.
  
  Naming a storefront the deployment has not configured is ignored so a build
  that knows about more than this deployment has still sells through the ones it
  has; naming *only* unknown storefronts is a mismatch and answers 404 rather
  than an empty store.
  
  Stripe's hosted checkout now brings its session id back on the return URL
  (`session_id={CHECKOUT_SESSION_ID}`). `verifyClaim` reads the session from that
  evidence and a returning browser had no other way to know it, so a web purchase
  could previously only be recognized when the webhook arrived.

- [#86](https://github.com/eigeninteractive/eigen-platform/pull/86) [`3dc7a3b`](https://github.com/eigeninteractive/eigen-platform/commit/3dc7a3b4a2792669924eccdd46f2e969924b3874) Thanks [@seenu-k](https://github.com/seenu-k)! - Erasure now outlives the provider. A notification arriving after
  `DELETE /api/engine/me` — a cancellation, a refund, a final renewal — could
  write a grant and a user id back for an account that asked to be forgotten:
  the transaction was anonymized by the purge, but nothing stopped the ledger
  from creating a fresh one. The ledger refuses to write for an account it
  cannot find, and reads an already-anonymized transaction as erased rather than
  as belonging to somebody else. The notification is still accepted and recorded
  as handled, because refusing it would only have the provider redeliver it for
  days against an account that is never coming back.
  
  A creation that lost an allowance slot to another of the same account's
  creations was reported as the allowance being spent. The guarded insert
  signals the two on the same column and they mean opposite things — NOT NULL is
  the insert declining to produce a slot because the allowance is gone, UNIQUE is
  another write having taken the number first while there was still room — so an
  account well under its limit could be told it had reached it. They are now
  distinguished, and contention is retried rather than reported.
  
  `entitlement_grants.user_id` is NOT NULL. It was nullable and never null: a
  grant is only ever about a person, where a transaction is also a record of
  money, so an erasure deletes grants rather than anonymizing them.

- [#86](https://github.com/eigeninteractive/eigen-platform/pull/86) [`3dc7a3b`](https://github.com/eigeninteractive/eigen-platform/commit/3dc7a3b4a2792669924eccdd46f2e969924b3874) Thanks [@seenu-k](https://github.com/seenu-k)! - Add the optional provider-neutral commerce runtime: fixed access capabilities,
  registered content, entitlements, commercial limits, verified transaction and
  webhook ingestion, restoration, reconciliation, and atomic creation usage.
  
  Game creation now requires a stable `creationId`. Retrying the same normalized
  create returns the original game; reusing that identity for different inputs is
  rejected. Rules may declare selected commercial content through the pure
  `contentForCreate` hook.
  
  `@eigeninteractive/server/testing` gains `withCreationId`, which stamps a fresh
  identity onto a creation body that has none, so an implementor's existing tests
  keep working by wrapping their request helper rather than editing every call.

### Patch Changes

- Updated dependencies [[`3dc7a3b`](https://github.com/eigeninteractive/eigen-platform/commit/3dc7a3b4a2792669924eccdd46f2e969924b3874)]:
  - @eigeninteractive/rules@0.8.0
  - @eigeninteractive/kernel@0.8.0

## 0.7.0

### Minor Changes

- [#67](https://github.com/eigeninteractive/eigen-platform/pull/67) [`d43e097`](https://github.com/eigeninteractive/eigen-platform/commit/d43e097e801366366c2c304b8e029686a0ac0337) Thanks [@seenu-k](https://github.com/seenu-k)! - Close the two ways something other than the device could touch a local game.
  `join` and `join-by-code` refuse origin `local` outright rather than relying on
  its status: a local game carries a short code like every game and sits at
  `ready` between the create and start writes, so a stranger holding the code
  could otherwise be seated as a second human into a game played on somebody's
  phone. A local game's recorded `minPlayers`/`maxPlayers` are now its roster,
  which is what the device's own session reports for the same game, rather than
  the rules' range the seating had to satisfy.
  
  The Durable Object also arms no alarm for a local-origin game. Such a game is
  created untimed, but a version's `applyAction` may still return an envelope
  `turnSeconds`, and `computeNextDeadline` honours that override ahead of the
  untimed branch; the Dart `Envelope` has no such field, so the device could
  never produce one and would know nothing about the timeout the alarm would
  commit — and the next batch it appended would collide with it.

- [#67](https://github.com/eigeninteractive/eigen-platform/pull/67) [`d43e097`](https://github.com/eigeninteractive/eigen-platform/commit/d43e097e801366366c2c304b8e029686a0ac0337) Thanks [@seenu-k](https://github.com/seenu-k)! - Add offline play against on-device bots: `origin` (`online` or `local`) on
  `GameSummary` and `Session`, `type` on `Bot`, and three routes for a
  local-origin game — `POST /games/local` (register and start a game already
  played on the device), `POST /games/{gameId}/local/transitions` (append a
  batch of the device's transition log against its current version), and
  `GET /games/{gameId}/local` (the whole record — the seed, the raw transitions,
  and the two instants the session does not carry — so a second device can pull
  the game and resume it). The Durable Object trusts an action on a bot seat
  from the game's creator only for a `local`-origin game, and suppresses bot
  wakes and turn/finish pushes for one, since its bots run on the device and its
  one human does not need telling it is their turn.

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/kernel@0.7.0
  - @eigeninteractive/rules@0.7.0

## 0.6.1

### Patch Changes

- [`4c39d16`](https://github.com/eigeninteractive/eigen-platform/commit/4c39d16739638a12001fdcef9c64de3640a01b76) Thanks [@seenu-k](https://github.com/seenu-k)! - Commit an aborted game's terminal status, monotonic session sequence, and
  live-data compaction in one Durable Object SQLite transaction. Repeated aborts
  now return the exact retained terminal sequence instead of announcing an
  unpersisted increment.
- Updated dependencies []:
  - @eigeninteractive/kernel@0.6.1
  - @eigeninteractive/rules@0.6.1

## 0.6.0

### Minor Changes

- [`54882cd`](https://github.com/eigeninteractive/eigen-platform/commit/54882cd6b847dd03011da2abb0dbdd33f82acd70) Thanks [@seenu-k](https://github.com/seenu-k)! - Simplify the pre-production engine contract around server-authoritative game
  creation, contiguous game versions, operation-specific mutation correctness,
  and short-lived WebSocket tickets. New games now use exactly the latest rules
  version; the capabilities endpoint and generic command-receipt protocol are
  removed. Rules declare allowed timing policies, and the kernel fixes charging
  and deadline-alarm behavior across timed transitions. Unknown public game IDs
  are rejected from the retained D1 registry before a Durable Object is derived
  or woken. Game and external-bot JSON bodies are capped at 64 KiB, and the
  server-only WebSocket closes clients that send application messages.
  
  Build all public TypeScript packages with tsdown, including declaration maps,
  from their own package dependencies rather than cross-workspace `node_modules`
  paths.

### Patch Changes

- Updated dependencies [[`54882cd`](https://github.com/eigeninteractive/eigen-platform/commit/54882cd6b847dd03011da2abb0dbdd33f82acd70)]:
  - @eigeninteractive/rules@0.6.0
  - @eigeninteractive/kernel@0.6.0

## 0.5.2

### Patch Changes

- [#24](https://github.com/eigeninteractive/eigen-platform/pull/24) [`1f0be89`](https://github.com/eigeninteractive/eigen-platform/commit/1f0be8931be65360fe349edcdb51595aac81856c) Thanks [@dependabot](https://github.com/apps/dependabot)! - Refresh the server workspace's dependencies.
  
  Runtime dependencies of this package move with it: `hono` 4.12 → 4.13, `jose`
  6.2.3 → 6.2.9, `@hono/zod-openapi` 1.5 → 1.6, and `openapi3-ts` 4.6.0 → 4.6.1.
  Consumers receive those ranges, which is why a dependency refresh is a release
  rather than an internal change.
  
  The rest is tooling and does not reach a published artifact: `wrangler`,
  `@cloudflare/workers-types`, `@cloudflare/vitest-pool-workers`, `@biomejs/biome`,
  `@types/node`, `tsx`, and `@changesets/changelog-github`. TypeScript is
  deliberately absent — `.github/dependabot.yml` holds its majors back, and the
  header there records why for each half of the repository.
  
  `server/examples/rps/worker-configuration.d.ts` is regenerated for the newer
  `wrangler`, which is the mechanical half of triaging one of these: the generated
  files are committed, and the bot cannot run the generators.
- Updated dependencies []:
  - @eigeninteractive/kernel@0.5.2
  - @eigeninteractive/rules@0.5.2

## 0.5.1

### Patch Changes

- Updated dependencies [[`e8be483`](https://github.com/eigeninteractive/eigen-platform/commit/e8be48352e5e6408ebb4bd05d7d0c00a162ec12e)]:
  - @eigeninteractive/rules@0.5.1
  - @eigeninteractive/kernel@0.5.1

## 0.5.0

### Minor Changes

- [`4e3e470`](https://github.com/eigeninteractive/eigen-platform/commit/4e3e4701be05aabceb6456304f9fadadc939d167) Thanks [@seenu-k](https://github.com/seenu-k)! - Deduplicate game creation on the `Idempotency-Key`, so a retried create returns
  the game it already made instead of a second one.
  
  Every other game mutation is committed by a game's Durable Object, which stores
  its receipt beside the state change. Creation has no game yet, so its receipt is
  two new columns on the `games` row — `create_command_id` and `create_request` —
  written in the same INSERT as the rest of it. A new
  `idx_games_create_key` UNIQUE index on `(created_by, create_command_id)` is what
  makes a second create under the same key impossible.
  
  - A retried `POST /games` returns the original `gameId` and `shortCode`, and
    fans out no second round of friend invites.
  - A retried `POST /games/solo` returns the same running game. It is two
    operations under one key: the create is recognised from its receipt, and the
    start is re-issued under an id derived from that key, which also resumes a
    create whose process died before the start landed.
  - Reusing a key for a materially different create is refused with
    `422 commandConflict`, matching the behaviour of every other mutation.
  - Keys are scoped per creator, so two callers may independently choose the same
    one.
  
  The receipt is kept for the life of the game, like the Durable Object's own
  receipts and for the same reason: an expired receipt would let an ancient retry
  become a new mutation. It costs nothing, because the row exists anyway.
  
  **Migration.** These columns are added to the initial D1 migration rather than a
  forward one, since no deployment exists yet: re-apply migrations
  (`wrangler d1 migrations apply`) and discard local development data
  (`rm -rf .wrangler`).

- [`15e2577`](https://github.com/eigeninteractive/eigen-platform/commit/15e257714336292d49ecb0445ff7b2a424f6c63d) Thanks [@seenu-k](https://github.com/seenu-k)! - Retry a transient Durable Object failure instead of turning it into a 500.
  
  A Durable Object call can fail for reasons unrelated to the command: the object
  was reset because its code was updated (which happens on every deploy), its host
  was rescheduled, a network hop dropped. Cloudflare marks those errors
  `retryable`. Until now they surfaced as `500 Internal server error`, which is the
  worst available answer — it carries a response, so a client cannot distinguish it
  from a deliberate server decision and correctly declines to retry. A player lost
  a move to a deploy.
  
  Every game stub call except the WebSocket upgrade now retries such a failure
  twice with jittered backoff (~300ms worst case), and each attempt builds a fresh
  stub, because Cloudflare documents that a `DurableObjectStub` must not be reused
  after it throws.
  
  This is safe only because every command the Worker sends carries a stable
  identity — the caller's `Idempotency-Key`, a derived id for create-solo's start,
  or a deterministic id for the account purge and the bot webhook — so the object
  either commits once or replays its receipt. `retryable` does **not** promise the
  operation was skipped; Cloudflare's guidance is to retry such errors *if requests
  are idempotent*, and receipts are what make them so. Overloaded errors are never
  retried, and an exception thrown by the game itself is never retried, since the
  predicate requires the runtime's own `retryable` flag.
  
  `isRetryableDoError` and `retryingGameStub` are exported for implementors calling
  a game stub directly.
  
  **Breaking, for direct `withRetry` callers only.** `RetryOptions.shouldRetry` is
  now required and `withRetry` moved to `@eigeninteractive/server`'s root module
  (the package export path is unchanged). It previously defaulted to the D1
  predicate, which silently made "retry with D1 semantics" the behaviour for any
  caller, including ones retrying something that was not D1. Pass
  `shouldRetry: isTransientD1Error` to keep the old behaviour.

- [`94532bc`](https://github.com/eigeninteractive/eigen-platform/commit/94532bc441537c7a269abb12a0c17ce14f8a2d2a) Thanks [@seenu-k](https://github.com/seenu-k)! - Check schema-version support exactly, and move creation authority to the server.
  
  **Breaking.** `Join` and `JoinByCode` replace `clientSchemaVersion: number` with
  `clientSchemaVersions: number[]`, the full set of versions the client build ships.
  
  The old field was a maximum, compared as `game.schemaVersion <= clientMaximum`.
  That is not a compatibility test: `GameModule.versions` is deliberately sparse — a
  build may ship `{1, 3}` once v2 has drained — so the comparison seated a `{1, 3}`
  client into a v2 game whose frames it cannot decode. The server now tests exact
  membership, before a seat is created.
  
  **Creation is the server's decision.** New games may only be created at the
  deployment's highest shipped version. A create asserting any other version is
  refused with `409 schemaUnsupported`, which clients already surface as "update
  your app". Previously the client's own newest version decided, so an app could
  race ahead of a server that could not run that version, and an old app could keep
  creating a version the operator had retired. An unshipped version now answers
  `schemaUnsupported` rather than a bare 400, matching the join gate.
  
  `EngineConfig.creatableSchemaVersions` overrides the default for the two cases it
  cannot express: rolling creation back after a bad rules release without
  unshipping the version that games already exist at, and a deployment whose
  `versions` are parallel variants rather than an upgrade sequence. Listing several
  does not make clients negotiate — a client always creates at the newest version it
  ships, and this decides whether that is allowed. A configured version the
  deployment does not ship fails at startup rather than at a player's first create.
  
  **New:** `GET /api/engine/capabilities` publishes `creatableSchemaVersions` and
  `supportedSchemaVersions`, so a client can tell whether it is compatible before
  trying. Nothing is required to read it: the refusal path carries the same
  information, and a stale client that ignores it behaves exactly as it does now.

- [`d6f16dd`](https://github.com/eigeninteractive/eigen-platform/commit/d6f16dd0f9fd4170440d009330424aa1c0181e9a) Thanks [@seenu-k](https://github.com/seenu-k)! - Carry the mutation command id in the standard `Idempotency-Key` request header,
  and require it.
  
  **Breaking.** Every game mutation now requires the `Idempotency-Key` header and
  no longer accepts a `commandId` body field. The server no longer mints one when
  it is absent: that fallback silently gave every attempt a fresh identity, which
  is no idempotency at all. A request without the header is refused with
  `400 idempotencyKeyInvalid`.
  
  Account, social and device routes are unchanged and require no key: they are
  set-like operations whose repetition already reaches the same state.
  
  `commandConflict` moves from 409 to 422, matching the `Idempotency-Key`
  specification and keeping 409 honest: every other 409 here means "your view is
  stale, resync and retry", which is exactly what a caller must not do with a key
  already committed for a different request.
  
  Leave, cancel and start no longer take a request body at all, so the empty
  `LobbyCommand` schema is gone.
  
  `@eigeninteractive/server/testing` gains `testMutationHeaders`, which supplies
  the bearer token, the content type, and a fresh key — or an exact one, to
  exercise a retry.
  
  Creation deduplicates on it too; see the create-receipt changeset.

- [`d87de0e`](https://github.com/eigeninteractive/eigen-platform/commit/d87de0eb19b0bfed248ea43f24ceb9fc62332db0) Thanks [@seenu-k](https://github.com/seenu-k)! - Make seat counts rules-authoritative with a new `playerLimits` hook.
  
  **Breaking.** `GameRules` gains a required `playerLimits({ config }) →
  { minPlayers, maxPlayers }`: the seats a version can actually be played with, read
  from the parsed config.
  
  Seat counts were entirely caller-supplied. `POST /games` and `POST /games/solo`
  took `minPlayers`/`maxPlayers` and validated them only against *each other*, and
  no hook existed to check them against the rules — so a client could create a
  three-seat game of a two-seat game. That is not a bigger game: `initialState`
  receives `playerCount` seats and hooks index by it, so the example RPS rules
  (`moves: z.tuple([move, move])`, `playerIndex as 0 | 1`) would mis-slot the third
  seat's move or fail state validation. RFC 0005 requires that caller-supplied
  derived values not exist; this closes the seat case.
  
  Creation now derives the bounds and validates the caller's range against them.
  The two body fields are **optional**: omitted means exactly what the rules
  declared, which is every fixed-size game. A caller may still *narrow* the range
  for one lobby (opening a 2-6 game as 3-6). A range reaching outside the derived
  bounds is refused with **422**, matching how a drifted `rated` assertion is
  refused rather than coerced. `playerLimits` returning a malformed range is a 500
  naming the hook, not a corrupt game.
  
  Twin fixtures gain a `playerLimits` case kind so TS/Dart drift on the seat
  declaration fails a test. It is the one twin the server enforces, so drift there
  breaks creation instead of a rendering detail — worth a case even in a fixed-size
  game.

- [`1c598e2`](https://github.com/eigeninteractive/eigen-platform/commit/1c598e24314fc89141008424fa65f39534245017) Thanks [@seenu-k](https://github.com/seenu-k)! - Repair D1 read models that have fallen behind the Durable Object, and add the
  operator surface that runs the same repair on demand.
  
  **The defect.** `GameStub.repokeFinish` existed, was tested, and **nothing called
  it.** A finish whose D1 apply fails keeps its outbox row in the DO precisely so it
  can be retried — but with no caller, that row was kept forever and the game's
  rating deltas were never written. Silent, permanent, and invisible from D1, which
  just holds a plausible row that stopped changing. The same silence is what a lost
  post-commit mirror write looks like, since `#mirrorD1` gives up after its retries
  rather than failing a commit whose truth is already durable.
  
  **`GameStub.reconcile(gameId)`** is the repair: rewrite D1's roster and summary
  rows from committed state, retry a retained finish, re-arm the alarm if it
  disagrees, and report what it found. Idempotent, so it is safe on a healthy game.
  It deliberately does **not** lazy-init — lazy init reads the games row *from D1*,
  so an object with no committed state has nothing more authoritative than the row it
  would be repairing, and reconciling it would read the stale copy, write it back,
  and report success. That case reports `initialized: false` instead.
  
  **A third cron job** finds candidates without being told which defect it is
  looking at: an active game long past its committed turn deadline (its alarm should
  have fired and written by now), or any non-terminal game with no D1 update for
  `mirrorStaleMs`. The second is the only signal that finds a stuck finish on an
  untimed game, which has no deadline to be late for. Oldest first, batch-capped —
  each candidate wakes a Durable Object, so this is the tightest of the three
  batches. New `lifecycle` options: `deadlineGraceMs` (6h), `mirrorStaleMs` (7d),
  `reconcileBatch` (100). `mirrorStaleMs` must stay below `untimedActiveTtlMs` or the
  reap aborts such a game before this can repair it.
  
  **New: `/api/ops`,** gated by an `OPS_TOKEN` secret. `GET /api/ops/games/{id}`
  shows the DO's view and D1's side by side; `POST /api/ops/games/{id}/reconcile`
  runs the repair. Every route answers **404** while `OPS_TOKEN` is unset, so a
  deployment that never configures one has no surface to probe rather than a guarded
  one. Not in the OpenAPI document and not in the generated clients: a player's app
  has no business knowing these routes exist.
  
  `inspect` returns the **unseated** session view — what a spectator sees, carrying
  no observation data — so it cannot become a cheating channel for a live game
  whoever holds the secret. The token is compared by SHA-256 digest in an
  accumulating loop, since Workers has no `timingSafeEqual`.
  
  **Breaking.** `GameStub.repokeFinish` is removed; `reconcile` supersedes it. Two
  operator entry points where one was a strict subset of the other gave a caller no
  way to know the narrow one was the right choice, and nothing outside tests called
  it. The Durable Object retains the retry as a private step of `reconcile`.

### Patch Changes

- [`517b06b`](https://github.com/eigeninteractive/eigen-platform/commit/517b06badf929f2ee8beb0a8670ac051acc2987a) Thanks [@seenu-k](https://github.com/seenu-k)! - Store command results as principal-scoped Durable Object receipts, and derive the
  deadline alarm from committed state.
  
  A retry carrying the same `(principal, commandId)` and the same canonical RFC 8785
  request replays the committed result; the same id carrying different intent is
  refused as `commandConflict` rather than guessed at. Receipts survive finish and
  cancel compaction. Identity-less system commands, such as a deadline timeout,
  store no receipt: they are idempotent because the kernel abstains once the state
  they were derived from has moved on.
  
  `CommitPlan.alarm` is gone. The host now derives the alarm from the committed
  deadline with the new `alarmForDeadline` helper and reconciles it after every
  command, so a `setAlarm` lost after its deadline committed repairs itself without
  a player having to act.
  
  Pre-production storage break: the Durable Object `commands` table is redefined in
  the initial migration rather than migrated forward. Discard local development
  state (`rm -rf .wrangler`) before running against it.
- Updated dependencies [[`517b06b`](https://github.com/eigeninteractive/eigen-platform/commit/517b06badf929f2ee8beb0a8670ac051acc2987a), [`6075b87`](https://github.com/eigeninteractive/eigen-platform/commit/6075b87bc44a2ca536c989531590a169b112b081), [`d87de0e`](https://github.com/eigeninteractive/eigen-platform/commit/d87de0eb19b0bfed248ea43f24ceb9fc62332db0), [`25b9239`](https://github.com/eigeninteractive/eigen-platform/commit/25b923910be86edbfd66a0cd7dbf8e3955fc3f67)]:
  - @eigeninteractive/kernel@0.5.0
  - @eigeninteractive/rules@0.5.0

## 0.4.1

### Patch Changes

- Charge budget clocks according to the persisted turn that ended, including
  budget-to-override, override timeout, and finishing transitions, and arm
  deadline alarms at the first genuinely expired millisecond.

- [#2](https://github.com/eigeninteractive/eigen-platform/pull/2) [`55f0ac8`](https://github.com/eigeninteractive/eigen-platform/commit/55f0ac878338a0141ba4e7f2ddb702f2a1a2ab75) Thanks [@seenu-k](https://github.com/seenu-k)! - Point package source, issue, changelog, and release metadata at the unified
  `eigen-platform` repository. Runtime behavior is unchanged.
- Updated dependencies [[`55f0ac8`](https://github.com/eigeninteractive/eigen-platform/commit/55f0ac878338a0141ba4e7f2ddb702f2a1a2ab75)]:
  - @eigeninteractive/kernel@0.4.1
  - @eigeninteractive/rules@0.4.1

## 0.4.0

### Minor Changes

- [#60](https://github.com/eigeninteractive/eigen-server/pull/60) [`4339dff`](https://github.com/eigeninteractive/eigen-server/commit/4339dff9c9f43bff9b9f482f6e9cd72f4f9476c7) Thanks [@seenu-k](https://github.com/seenu-k)! - Pagination cursors are now opaque tokens, and empty query parameters are treated as absent.
  
  Every paged list could silently return nothing. A client that sent an optional
  query parameter it had no value for produced `?cursor`, which arrives as the
  empty string, and `z.coerce.number()` is `Number()`, so `""` became `0`. Zero is
  a structurally valid integer cursor meaning "strictly older than the beginning of
  time", so the request did not fail: the lobby, both `games/mine` buckets, the
  friends list and every history screen returned `200` with an empty array. Nothing
  was logged, because nothing had gone wrong as far as any layer could tell.
  
  Three changes, each closing a different part of it:
  
  - **`cursor` is now an opaque string** rather than a bare epoch-millisecond
    integer, and paged responses carry a **`nextCursor`** that is null exactly when
    the list is exhausted. There is no byte string that accidentally decodes to the
    beginning of time, so the failure above cannot recur by construction. A cursor
    that does not decode is a `400` with the new `invalidCursor` code.
  - **The cursor carries the row id alongside the sort value**, so pages no longer
    drop a row when two games share a timestamp - a limitation the previous
    implementation documented but did not fix. The comparison is a SQLite row value
    (`(sortKey, id) < (?, ?)`), which is planned against the same index.
  - **Query parameters are parsed, never coerced.** This is the origin of the whole
    failure, and it took four correct layers to become invisible. `Number(null)` is
    `0`, so `z.coerce.number().int().min(0)` genuinely accepts null; the emitted
    schema honestly reported `["integer", "null"]`; `openapi-generator` correctly
    dropped its `if (x != null)` guard, because the API had declared null welcome;
    dio rendered that null as a bare `?to=`; and the server coerced `""` back to
    `0`. No library was misbehaving. Integer query parameters now parse from a
    strict pattern, so they reject null and empty alike, which means the generated
    client omits an absent parameter on its own and a malformed one is a loud `400`
    rather than a plausible, wrong `200`. `?pool=` and `?to=` were failing the same
    way and are fixed by the same change.
  
    A contract test now asserts that no query parameter in the published document
    is nullable, which is the tell that was invisible in review: `.min(0)` was
    nullable and `.min(1)` was not.
  
  Because `nextCursor` is now an answer rather than something a client infers from
  a short page, callers no longer need to know how any list is sorted, and a final
  page that happens to be exactly full no longer triggers one pointless request.
  
  Breaking for direct API consumers: `cursor` is a string, and the four paged
  responses (`Lobby`, `MyGames`, `PlayerGames`, `FriendsGames`) gained a required
  `nextCursor` field. The generated Dart client and `eigen_flutter` are updated to
  match.

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/kernel@0.4.0
  - @eigeninteractive/rules@0.4.0

## 0.3.1

### Patch Changes

- [#55](https://github.com/eigeninteractive/eigen-server/pull/55) [`13ac3e3`](https://github.com/eigeninteractive/eigen-server/commit/13ac3e38ab18a8da39e09392bc3a70226d0b3bf2) Thanks [@seenu-k](https://github.com/seenu-k)! - Serve a placeholder app icon instead of linking one that is not there.
  
  Every page the engine renders linked `/favicon.png` and `/icons/Icon-192.png`
  unconditionally. Those are static assets from the game's own `public/`, which a
  fresh scaffold ships holding a single `.gitkeep`, so until a Flutter web build
  landed there the browser tab was blank and all four manifest icons 404ed. An
  Android-only game, which never runs `build:web`, stayed that way permanently,
  even though the download page's hero already had a fallback for exactly this
  case.
  
  The shell now links the EigenInteractive mark, served by the worker at
  `/_eigen/icon/v1/mark.svg` and drawn in the game's `site.primaryColor`, and the
  manifest advertises that single scalable icon rather than four missing PNGs.
  Apple's touch icon is omitted rather than pointed at a missing file, since it
  has no SVG support.
  
  It is a placeholder, not a default: as soon as `favicon.png` exists in
  `public/`, the shell links the game's own icons everywhere and the placeholder
  goes unused.
  
  The probe behind that decision was split in two. `hasWebBuild` asks for
  `index.html` and still gates the "Play on the web" button; the new
  `hasAppIcons` asks for `favicon.png` and gates every icon. They used to be one
  question on the grounds that `flutter build web` emits both together, which is
  true for a game that ships on the web and wrong for the case worth supporting:
  an Android-only game that copies its launcher icons into `public/` now gets
  them. `hasAppIcons` checks the response's content type as well as its status,
  because the scaffold's `single-page-application` fallback answers `200 OK` with
  `index.html` for any asset that is missing.
- Updated dependencies []:
  - @eigeninteractive/kernel@0.3.1
  - @eigeninteractive/rules@0.3.1

## 0.3.0

### Minor Changes

- [#51](https://github.com/eigeninteractive/eigen-server/pull/51) [`d0b28f4`](https://github.com/eigeninteractive/eigen-server/commit/d0b28f4397a3363027b469982451a87b282bbd25) Thanks [@seenu-k](https://github.com/seenu-k)! - The socket now carries one message, a complete per-seat **session snapshot**, and every accepted command answers with the same value. `roster`, `sync` and `frame` as separate message kinds are gone.
  
  This is a breaking wire change, and it fixes a class of bug rather than an instance. The old shape asked a client to assemble one session out of four sources, each carrying a different slice of the truth under a different versioning scheme: an HTTP summary that carried status, unversioned `roster` messages that stopped at the lobby, a `sync` on mid-game open that carried only a version, and versioned `frame` messages that carried neither. Read that list for "how does a client learn the game became `active`" and the answer is that it cannot. Nothing on the live channel said so. A creator sitting in a full waiting room never saw a Start button, and every seat stayed in the waiting room after the game began, until the screen was disposed and re-entered.
  
  ```jsonc
  {
    "type": "session",
    "seq": 7,                    // monotonic per game, incremented by EVERY commit
    "gameId": "…", "shortCode": "ABC123", "access": "private",
    "schemaVersion": 1, "config": { … },
    "turnSeconds": null, "budgetSeconds": null, "incrementSeconds": null,
    "rated": false, "ratingPool": null,
    "minPlayers": 2, "maxPlayers": 2, "createdBy": "…",
    "status": "active",          // what moves
    "players": [ … ],
    "version": 3,                // null in the lobby
    "frame": { … }               // THIS seat's observation; null in the lobby
  }
  ```
  
  It is sent on socket open at **every** status, and after every committed change, lobby or state. Being complete makes it idempotent: a client that applies the newest one it has seen is correct however many it missed, so there is nothing to reconstruct and no second channel to correlate against. It carries the immutable header as well as the moving parts because a game screen must not need a second source; the D1 summary stays what it always was, the index behind lists and discovery.
  
  Hidden information is safe by construction rather than by vigilance. The envelope is projected per seat before it is sent, `frame` is only ever the receiving principal's own seat's view resolved against the roster at send time, and a socket holding no seat gets the envelope with `frame: null`, which is how a viewer learns the game started at all.
  
  **`seq` is the new ordering key**, because `version` cannot order a lobby change that has none. Apply a snapshot when `seq` exceeds the one you hold; that single comparison resolves a command response racing its own socket push, a duplicate delivery, and a reconnect that missed nothing. One clause is added, and it is a property of the state machine rather than an exception: a `finished` or `aborted` snapshot applies whatever its `seq`, because those statuses are absorbing and the abort teardown drops the storage the counter lives in.
  
  Gap recovery is unchanged and still animates. `GET /games/{id}/frames?from=&to=` still fills a version jump, and the missing span is played through **under the previous envelope**, so only the real snapshot may move `status`, `players` and `seq`. A client that missed a finish therefore animates the moves and then shows the outcome, instead of displaying a finished game while mid-game moves play.
  
  New and changed surface:
  
  - `GET /games/{id}/session` returns the snapshot over HTTP, for the paths that have no socket.
  - `LobbyAccepted`, `Joined` and `Roster` are gone. `CommandAccepted` and `SoloStarted` are now `{ session }`.
  - `RosterSnapshot` and `SyncMessage` are removed from the exported protocol types; `SessionSnapshot` replaces them. `FrameMessage` remains, as the payload inside a snapshot and the element type of the range fetch.
  - `GameStub` gains `session(gameId, userId)`.
  - The Durable Object's `meta` table gains `seq`, `short_code` and `outcomes`. Pre-1.0 and with no games depending on the engine, these are edited into the init migration in place rather than added as a second one, so **local `.wrangler` state predating this must be deleted**. Outcomes are retained rather than drained by the finish compaction, because they are kernel output that no transition row holds, so a cold open of a finished game could not otherwise be answered from the DO alone.
  
  One incidental fix rides along: `frame` was typed non-nullable in the generated Dart client, because a nullable `$ref` lost its null branch on the way into the OpenAPI document. The schema now spells it as a union, so it emits `anyOf: [$ref, {type: null}]` and generates as `Frame?`. A lobby session would have crashed the old typing on arrival.

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/kernel@0.3.0
  - @eigeninteractive/rules@0.3.0

## 0.2.5

### Patch Changes

- [#46](https://github.com/eigeninteractive/eigen-server/pull/46) [`4efa591`](https://github.com/eigeninteractive/eigen-server/commit/4efa591cb75546194a4a6bc8ed984bf78c9cf782) Thanks [@seenu-k](https://github.com/seenu-k)! - Em dashes are gone from every line this repository writes. Most of that is comments and documentation, but some of it is text that ships:
  
  - **Error and response messages.** `State updated, try again` (kernel `stateUpdated`), `Too many requests in a short window. Slow down and try again.`, `Unsupported image type '…'. Use image/jpeg, …`, `Account deletion failed. Please try again`. Dispatch on `code`, never on `error`, so nothing that follows that rule is affected.
  - **OpenAPI descriptions**, and therefore the generated `eigen_api` Dart client and the published HTTP reference. Wording only; no operation, schema or status code moved.
  - **Engine-rendered public pages.** A page title now reads `Terms of Service: My Game`, joined with a colon rather than a dash, and the `/j` share description separates the versus line with a comma.
  - **`create-eigen-game`'s own output**, including the greeting, the missing-tooling report and the scaffolded project's README.
  
  `worker-configuration.d.ts` is untouched: it is Cloudflare's generated runtime types, reproduced by `wrangler types`.
- Updated dependencies [[`4efa591`](https://github.com/eigeninteractive/eigen-server/commit/4efa591cb75546194a4a6bc8ed984bf78c9cf782)]:
  - @eigeninteractive/kernel@0.2.5
  - @eigeninteractive/rules@0.2.5

## 0.2.4

### Patch Changes

- [#34](https://github.com/eigeninteractive/eigen-server/pull/34) [`905b841`](https://github.com/eigeninteractive/eigen-server/commit/905b841158238c21bd7086d9a73e23a7a0fb4ba3) Thanks [@seenu-k](https://github.com/seenu-k)! - Reword the footer credit to `Built with EigenInteractive`, linking only the
  name, accent-coloured and without an underline. A custom `madeByCredit` that names the
  engine keeps the link on that word; one that does not renders as plain text.
  
  Every link the engine renders (the legal pages, the store buttons, the credit)
  now opens in a new tab, and the `/j` share page honours `madeByCredit`
  instead of always showing the default.
- Updated dependencies []:
  - @eigeninteractive/kernel@0.2.4
  - @eigeninteractive/rules@0.2.4

## 0.2.3

### Patch Changes

- [#32](https://github.com/eigeninteractive/eigen-server/pull/32) [`258c2d7`](https://github.com/eigeninteractive/eigen-server/commit/258c2d7c53f31dfcfa8fa22832f378c0eaf3c4be) Thanks [@seenu-k](https://github.com/seenu-k)! - Give the download page something to look at, and stop it offering links it cannot honour.
  
  The page now leads with the app's own launcher icon, centres itself rather than
  clinging to the top of an empty viewport, and ends in a footer on every page:
  the operator's copyright and legal links when `site` is configured, and a credit
  line either way. `site.madeByCredit` overrides that line or removes it with
  `null`, mirroring the Flutter shell's `Branding.madeByCredit`.
  
  Before a web build exists there is no app icon to show, so the EigenInteractive
  mark stands in: inline SVG drawn in the page's own tokens, so it takes a
  configured `primaryColor` and follows the visitor's colour scheme. A game with
  neither a web build nor store URLs has nothing to offer at all, and now says
  `Coming soon.` instead of ending after the tagline.
  
  Two fixes behind it. The "Play on the web" button and the icon are now shown
  only when a Flutter web build is actually deployed: the `ASSETS` binding is
  bound from the first `wrangler dev` whether or not `public/` has anything in it,
  so the button was sending visitors to `/`, which redirected straight back. And
  `--on-primary` is now paired with `--primary` per colour scheme, computed from
  luminance for a game that configures its own: white on the dark scheme's light
  teal was the one pairing in the palette that failed contrast outright.
- Updated dependencies []:
  - @eigeninteractive/kernel@0.2.3
  - @eigeninteractive/rules@0.2.3

## 0.2.2

### Patch Changes

- [#27](https://github.com/eigeninteractive/eigen-server/pull/27) [`c7e1172`](https://github.com/eigeninteractive/eigen-server/commit/c7e1172497088a38e5d09167b12e60b3f402f9c5) Thanks [@seenu-k](https://github.com/seenu-k)! - Give the engine-rendered public pages the EigenInteractive look: Space Grotesk
  on headings and the call to action, and the Material 3 palette generated from
  `Colors.teal`, the same seed the Flutter shell now defaults to, so a game that
  has configured nothing reads as one product across its app and its pages.
  
  The palette replaces three unrelated defaults: `#4f46e5` in the stylesheet,
  `#6750a4` on `/download` and in the web manifest, and Material's baseline
  neutrals, which were tinted for a purple brand. The neutrals here are
  `ColorScheme.fromSeed` output too, which is why the greys are faintly green.
  
  `--primary` also gets a dark-scheme value. It previously kept its light value on
  a dark ground. A game that sets `site.primaryColor` still wins in both schemes,
  that arrives as an inline style on the root element, which beats the stylesheet.
  
  Both faces are served by the worker at versioned, immutable paths and declared
  with `font-display: swap`, so nothing blocks the first paint and one fetch is
  reused across every page, every game on the origin and every later session.
  They are fronted by `caches.default`, because a Worker response is not
  edge-cached automatically and the immutable header alone only reaches the
  device. Nothing is requested from a font CDN, so an operator's domain gains no
  third party. Together they are roughly 90KB of the worker's 3MB compressed budget,
  subset to latin plus punctuation, currency and arrows.
  
  Each face is committed twice: the `.woff2` a font tool can open, and a generated
  `.ts` module holding its base64, which is what the worker imports. `pnpm run
  fonts` regenerates the second from the first and `fonts:check` verifies it in
  CI, so the two cannot drift. `tsup` could inline a `.woff2`, but
  `vitest-pool-workers` resolves worker-side modules outside vite's plugin graph,
  so the route would have answered 500 in the test suite while working in
  production, the same reason `site.css` renders empty under test today.
- Updated dependencies []:
  - @eigeninteractive/kernel@0.2.2
  - @eigeninteractive/rules@0.2.2

## 0.2.1

### Patch Changes

- [#19](https://github.com/eigeninteractive/eigen-server/pull/19) [`993883f`](https://github.com/eigeninteractive/eigen-server/commit/993883f8bb71ebfb36708e2badd7ae98859b7094) Thanks [@seenu-k](https://github.com/seenu-k)! - Use **EigenInteractive** as the product name throughout, matching the domain,
  the npm scope and the GitHub organization. Package descriptions, READMEs and
  the OpenAPI document title change; every identifier (`@eigeninteractive/*`,
  `eigen_flutter`, `create-eigen-game`, the `Eigen-Signature` header) is
  untouched.
- Updated dependencies [[`993883f`](https://github.com/eigeninteractive/eigen-server/commit/993883f8bb71ebfb36708e2badd7ae98859b7094)]:
  - @eigeninteractive/kernel@0.2.1
  - @eigeninteractive/rules@0.2.1

## 0.2.0

### Minor Changes

- [#5](https://github.com/eigeninteractive/eigen-server/pull/5) [`ddd4893`](https://github.com/eigeninteractive/eigen-server/commit/ddd4893a7e45c743345adbd56dbc6870f6dbb042) Thanks [@seenu-k](https://github.com/seenu-k)! - Clean up public API surface

### Patch Changes

- Updated dependencies [[`ddd4893`](https://github.com/eigeninteractive/eigen-server/commit/ddd4893a7e45c743345adbd56dbc6870f6dbb042)]:
  - @eigeninteractive/kernel@0.2.0
  - @eigeninteractive/rules@0.2.0

## 0.1.0

Initial release. The Eigen engine, a server-authoritative engine for turn-based
multiplayer games on Cloudflare Workers.

Documentation: <https://eigeninteractive.com>

Subsequent entries in this file are generated by
[changesets](https://github.com/changesets/changesets); do not edit them by hand.
