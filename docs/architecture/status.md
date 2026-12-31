# Platform status

The [architecture records](README.md) define the platform. This page tracks
delivery and open work. See [CI](https://github.com/eigeninteractive/eigen-platform/actions/workflows/checks.yml)
for current validation and the [compatibility table](https://eigeninteractive.com/docs/reference/compatibility)
for released versions.

## Current product assumptions

- There are no production games or compatibility commitments.
- Finished games are retained indefinitely and every referenced rules version
  remains installed.
- One SQLite Durable Object is authoritative for each initialized game; D1 is
  the registry and query/read model.
- TypeScript rules are authoritative. Dart twins exist for immediate UX and are
  checked with shared fixtures, but never authorize a server transition.
- Game schema versions are the contiguous prefix `1..latest` on server and
  client.
- New games always use the server's latest version. An older client must update;
  a client ahead of the deployment reports a server-update mismatch.
- Clients keep a replica of the read model and read every screen from it. The
  replica is a cache of the server except for a game played on the device, which
  is the only copy of that game until it synchronizes.
- There is no generic public command identity, capability endpoint, runtime
  contract digest, or durable client command journal. Creation alone has an
  operation-specific identity because a duplicate game can consume a commercial
  allowance or concurrent slot twice.
- Commerce is optional and deployment-local. Its access capabilities are
  authenticated product permissions, not protocol capability negotiation.
- WebSockets authenticate with short-lived, game-scoped tickets obtained over
  authenticated HTTPS. Session tokens never appear in socket URLs.

## Delivered

- Each Flutter rules version decodes frames and builds a typed board context
  for live, offline and replay views. The Worker and Flutter rules
  implement the same four creation hooks for seat limits, timing choices,
  rating pools and bot eligibility.

- [Better Auth](0015-better-auth.md) runs per game. The local launcher
  supports explicit guest play and email codes without cloud credentials.

- [Repository cutover](0010-platform-cutover.md) is complete. The platform
  builds and publishes from this repository. The [contributor guide](../../CONTRIBUTING.md)
  covers the shared Dart workspace, generation and local checks.
- The server owns transitions, timing, reconciliation, per-player views and
  replay. Both creation routes use `creationId` to prevent duplicate games and
  charges against commercial limits.
- [Decisions](../../web/docs/reference/envelope.md) cover sequential turns,
  simultaneous responses and optional claims. The game chooses how to resolve
  them. Multiple required seats can run independent banks under one alarm.
- The pure Dart client coordinates HTTP, sockets and gap recovery. Flutter
  provides embeddable game UI. The app shell and Firebase adapter are separate
  packages.
- [Offline play](0012-offline-play.md) supports local bots and server replay
  of imported games. The [device replica](0013-device-replica-and-sync.md)
  feeds the UI. The [web shell](0014-web-application-shell.md) precaches the
  app for offline startup.
- [Commerce](0011-commerce-entitlements-and-access.md) includes catalogs,
  access policies, limits, claims, restoration, webhooks and reconciliation.
  The shell integrates Google Play Billing. Flutter provides hosted Stripe
  and Razorpay storefronts.

## Open implementation gaps

- A newer D1 summary can block a delayed roster update. Repair can reset
  activity time, cleanup can abort a game that finished after selection,
  and a failed finish can drop out of scheduled recovery.
- Replay and live gap recovery fetch one page of up to 1,000 frames.
  A partial replay can be cached as complete.
- A gateway error can be shown as a rejected move without a session refresh.
  Joining by code still runs inside a provider subject to read retries.

- Real Google OAuth, Resend and SES delivery and installed Android session
  acceptance require a configured pilot deployment.

- The [portable schema profile](0006-portable-schema-profile.md#implementation-notes)
  and Dart generator still differ on some keywords.

## Next product work

1. Build the first real game on the published scaffolder and use that experience
   to prioritize developer-experience fixes.
2. Revisit [upstream blockers](../blockers.md) when their
   dependencies move.
3. Add deferred retention, resource, replay, or offline machinery only when a
   measured product need justifies it.
4. [Test the Google Play, Stripe and Razorpay storefronts](https://github.com/eigeninteractive/eigen-platform/issues/87) against provider
   sandboxes with the first consuming game's merchant accounts and product
   identifiers, and add an App Store storefront once a game sells on iOS.
5. Define the engine-owned analysis execution boundary before enabling
   `analysis.use` or `analysis.run.success` in a production catalog, including
   atomic success metering and failure semantics.

### Commerce production gaps

- One-time refunds rely on provider notifications. Add backfill for missed
  notifications, including the Play Voided Purchases API.

## Deliberately deferred

- automatic deletion or cold storage of finished games;
- sparse schema-version retirement;
- exact historical response-byte replay;
- contract digests;
- generic resource-budget abstractions outside RFC 0011's closed commercial
  metrics and limit policies;
- durable offline command queues; and
- generic automatic retries for ambiguous mutations.

Each deferred item needs a measured product requirement or incident before it
adds runtime state or protocol surface.
