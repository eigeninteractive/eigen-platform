# Platform status

Last updated: 2026-09-12.

This is a progress ledger, not a normative contract. The accepted RFCs are the
authority; [RFC 0009](0009-compatibility-simplifications.md) supersedes the speculative
compatibility and command machinery from earlier phases.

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
  authenticated HTTPS. Firebase ID tokens never appear in socket URLs.

## Completed work

| Area                     | Result                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| ------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Repository               | Server, Flutter client, docs, release automation, and checks live in `eigen-platform` with a generated platform inventory.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| State authority          | Durable Object transitions and SQLite state are authoritative; D1 mirrors are repaired by reconciliation.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| Timing correctness       | The prior turn's timing source determines budget charging; deadline alarms reconcile from durable state.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| Version compatibility    | Registries reject gaps, create requires exact latest, and join/read use `gameVersion <= clientLatestSchemaVersion`. `/capabilities` is removed.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| Mutation model           | Generic receipts and public `Idempotency-Key` requirements are removed. Lifecycle and membership operations rely on their operation-specific idempotence.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| Creation identity        | Both create routes require a client-minted `creationId`; D1 binds it to the creator and canonical input fingerprint in the same transaction as the game, usage, and capacity.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| Commerce core            | Optional catalogs, fixed capabilities, content ownership, limits, a normalized transaction/grant ledger, access projection, claims, restoration, hosted checkout/management seams, provider-authenticated webhooks, and scheduled reconciliation are implemented.                                                                                                                                                                                                                                                                                                                                                                                                                            |
| Commerce clients         | Generated OpenAPI/Dart models, the pure-Dart `CommerceRepository`, the Flutter `PurchaseGateway`/`HostedStorefront` ports with `CommerceService`, and shell-safe creation retries are implemented. `eigen_flutter` implements the Stripe and Razorpay hosted storefronts and `platformStorefronts`, which carries no storefront on iOS or macOS; `eigen_shell` implements Google Play Billing, the URL launcher, and the store screen with restore, subscription management and upgrade prompts. A game that does not use the shell builds its own presentation on `CommerceService`. There is no App Store storefront, and none of the storefronts has been run against a provider sandbox. |
| Creation policy          | Versioned server rules validate player limits and timing options after parsing config. Flutter may mirror these rules for responsive UX.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| Socket authentication    | Authenticated HTTP mints a signed 60-second game ticket; upgrade verification happens before Durable Object routing.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| Unknown game routing     | Public commands and session reads prove the retained D1 row exists before deriving or waking a Durable Object.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| Basic input bounds       | Hono rejects game and bot JSON bodies above 64 KiB before auth/parsing; the server-only socket closes clients that send application messages.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| TypeScript packaging     | Public packages use one idiomatic `tsdown` build for JavaScript, declarations, JavaScript source maps, and declaration maps. Sources ship for editor navigation.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| Dart generation          | `eigen_codegen` is a separate pure-Dart development package. Its portable schema compiler enforces supported constraints and rejects unknown semantics instead of silently dropping them.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| Dart client core         | `eigen_client` is an independent publishable pure-Dart package. One configured `EigenClient` owns generated HTTP resources, repositories, socket tickets, player batching, and live-session gap recovery. Flutter supplies authentication and transport policy without importing generated API classes.                                                                                                                                                                                                                                                                                                                                                                                      |
| Firebase adapter         | `eigen_flutter` exposes provider-neutral auth, token, analytics, navigation-observer, and notification ports. `eigen_firebase` owns the Firebase SDKs, Android integration, Firebase configuration CLI, and explicit telemetry policy.                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| Flutter package boundary | `eigen_flutter` is embeddable and owns no root app, routes, or product flows. `eigen_shell` owns the complete first-party application, while `eigen_firebase` is an optional sibling adapter that returns provider overrides.                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| Split release wiring     | The platform inventory, local overrides, checks, scaffolder templates, implementor docs, changelogs, and namespaced `eigen_shell` pub.dev workflows describe the same package graph and dependency order.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| Local checks             | Server work runs once; the implementor-documentation and scaffold shards then run concurrently with the Dart ones, which run in sequence among themselves because they share one pub workspace. CI shards all of them. Local dependency overrides are generated ignored files.                                                                                                                                                                                                                                                                                                                                                                                                               |
| Offline play             | A pure-Dart local kernel and an optional `LocalGameRules` twin let a device play a game against on-device bots with no network; the server registers the game's `origin`, replays an imported device log through the authoritative TypeScript rules, and a disagreement between the two surfaces as `diverged` rather than resolving silently.                                                                                                                                                                                                                                                                                                                                               |
| Device replica           | Every screen reads a Drift replica of the server's read model, filled by one sync pass over `GET /me/sync` and written by that pass, the open game's session and the local engine. Games played on the device are rows in the same tables, so no list merges two sources. D1 mirror writes are ordered by the game's `seq`, and history syncs by the order finishes committed in — an append-only `game_finishes` sequence — rather than by finish time.                                                                                                                                                                                                                                     |

## Completion

The architectural rewrite is complete. A clean GitHub checkout passes the
manifest, server, Dart, Flutter, shell, dartdoc, implementor-documentation, and
Android/web scaffold shards. The unified
release process has published every package from `eigen-platform`, the live
documentation deploys from this repository, and registry versions match
the manifests in this repository.

This does not mean the product is production-mature. It means this repository is
the current platform rather than a future replacement. New work should be framed
as a normal feature, bug, dependency upgrade, or production-readiness requirement.

## Next product work

1. Build the first real game on the published scaffolder and use that experience
   to prioritize developer-experience fixes.
2. Revisit the two current [upstream blockers](../blockers.md) when their
   dependencies move.
3. Add deferred retention, resource, replay, or offline machinery only when a
   measured product need justifies it.
4. Run the Google Play, Stripe, and Razorpay storefronts against provider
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
- generic automatic retries for ambiguous mutations. RFC 0011 requires a
  stable, operation-specific identity for the two game-creation routes before
  commercial limits ship.

Each deferred item needs a measured product requirement or incident before it
adds runtime state or protocol surface.
