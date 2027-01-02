# Changelog
## [0.13.0] - 2027-01-02
### Added
- Expose the repository types returned by EigenClient and the GamesPage result from the main library.

### Changed
- BREAKING: Start with a single replica schema. Use a fresh development profile when adopting this build.
- BREAKING: Pass EigenClient a configured Dio without a separate baseUrl. Use client.games and client.commerce for repositories and the main import for newGameCreationId and newCheckoutOperationId.
- Requires eigen\_api 0.18.0, generated from engine 0.18.0.

### Fixed
- Reject conflicting placements within a team before recording an offline result.

## [0.12.1] - 2027-01-01
### Added
- Cache account preferences, queue offline changes and merge edits per field during sync.

### Changed
- Requires eigen\_api 0.17.0, generated from engine 0.17.0.

## [0.12.0] - 2026-12-31
### Changed
- BREAKING: Use Decision for offline turns, collections and optional claims, Envelope.finished for results, and LifecycleTimeout.expired for timed-out seats. Persist reaction eligibility and concurrent clocks.
- Read the trigger from data.type in applyLifecycle. TimingContext uses absolute deadlines without windowMillis.
- BREAKING: Type frames and transitions by observation. Move creation settings to versioned rules and allow fixed clock values.
- BREAKING: Use runtime.dart for adapter internals. Read complete paged replays and refresh game sessions after ambiguous writes.
- Requires eigen\_api 0.16.0, generated from engine 0.16.0.

## [0.11.1] - 2026-12-31
### Changed
- Requires `eigen_api` 0.15.0, the client generated from engine 0.15.0.

## [0.11.0] - 2026-12-29
### Changed
- Require Dart 3.14 and verify local random streams against the server's explicit sfc32 generator.

## [0.10.1] - 2026-11-19
### Changed
- Requires `eigen_api` 0.14.0, the client generated from engine 0.14.0.

## [0.10.0] - 2026-11-19
### Fixed
- Scope persisted purchase deliveries to the signed-in account.

## [0.9.1] - 2026-11-18
### Changed
- Requires `eigen_api` 0.13.0, the client generated from engine 0.13.0.

## [0.9.0] - 2026-10-29
### Changed
- GameRepository.sessions no longer accepts an inject stream: repository HTTP responses enter the session coordinator automatically. GameSocket.connect surfaces GameConnectionException and stops on permanent failures.

### Fixed
- Automatically serialize authoritative HTTP sessions with socket snapshots; surface connection failures with one retry owner and restore same-sequence reconnects.
- Notify database watchers when deleting an account by using typed Drift deletes, while preserving other accounts on the device.

## [0.8.0] - 2026-10-12
### Changed
- Requires `eigen_api` 0.12.0, the client generated from engine 0.12.0.

## [0.7.0] - 2026-10-12
### Changed
- Requires `eigen_api` 0.11.0, the client generated from engine 0.11.0, so it resolves beside an `eigen_flutter` built for that engine.

## [0.6.0] - 2026-09-17
### Changed
- A sync request is answered by a completed pass that began pulling after it was made, instead of joining a pass in flight: passes never overlap, a burst of triggers costs one pass, a request made mid-pull still gets its own, and a failed pass answers nothing. `SyncPass` takes a `SyncLock` so processes sharing a replica, such as browser tabs, share passes too, and `run` answers null when an earlier pass already covered the request.
- `AccountReplica.applySync` takes `pulledAt`, and `lastSyncedAt` is the moment the last completed pass began pulling, written only by the page that completes it. `AccountReplica.lastSyncedAt()` reads it.

## [0.5.0] - 2026-09-16
### Added
- A replica of the server's read model on the device, in Drift. `AccountReplica` and `PublicReplica` answer every list, profile, rating, friend and replay as a live query; `SyncPass` fills them from one `GET /me/sync` and uploads the games this device decided; `replicatedSessions` opens a game from the replica and writes each session it applies back.
- `AccountRepository` for the caller's own account: the sync read, a page of history older than the device holds, the profile, and its mutations.

### Changed
- `GameSummary` carries `seq`, the game's revision in its Durable Object, so a write is applied only when it is not older than what a client already holds.
- A local game is rows in the same tables as any other game. `LocalGameStorage` replaces the `LocalGameStore` port, and a commit appends one transition and one frame instead of rewriting the whole log as a document.

### Removed
- `ProfileRepository`, `GameRepository.getMyGames`, `RatingRepository.getMyRatings`, `RatingRepository.getMyRatingHistory`, `SocialRepository.getFriends` and `getFriendRequests`: what they fetched arrives in the sync read and is read from the replica.

## [0.4.0] - 2026-09-16
### Changed
- `Bot.tier` is required: every bot belongs to exactly one commercial tier, `standard` unless the deployment prices it differently, so constructing a `Bot` now needs one.

## [0.3.0] - 2026-09-15
### Added
- `CommerceRepository` and the generated access and catalog types for verified claims, restoration, hosted checkout, and subscription management.

### Changed
- Game creation requires a stable `creationId`; `newGameCreationId()` mints one so a retried creation resolves to the original game, and `newCheckoutOperationId()` does the same for hosted checkout.
- `CommerceRepository.getCatalog` takes the storefronts this build can buy through, so the Worker consults only those providers' pricing APIs.

## [0.2.0] - 2026-09-13
### Added
- The local half of offline play: EigenRng, a port of the engine commit kernel for an untimed game, LocalGameRules, the record and its store port, the bot-runner port, and LocalGameEngine.
- LocalGameSync, which carries a device local games to the server by replaying their logs, and localRecordFromRemote, which rebuilds a record from the server copy.
- GameRepository methods for the three local-game routes, and getWholeLocalRecord, which follows the record route pages so a resumed game is never rebuilt from a truncated log.
- jsonEquals, value equality for two codecs of one JSON schema, where an absent key and a written null are the same value.

## [0.1.1] - 2026-09-11
- Require every replacement game session to have a higher authoritative
sequence while continuing to prevent a terminal game from being resurrected
by a later active snapshot.

## [0.1.0] - 2026-08-21
- Initial pure Dart client and domain package.

[0.13.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.12.1...eigen_client-v0.13.0
[0.12.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.12.0...eigen_client-v0.12.1
[0.12.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.11.1...eigen_client-v0.12.0
[0.11.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.11.0...eigen_client-v0.11.1
[0.11.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.10.1...eigen_client-v0.11.0
[0.10.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.10.0...eigen_client-v0.10.1
[0.10.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.9.1...eigen_client-v0.10.0
[0.9.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.9.0...eigen_client-v0.9.1
[0.9.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.8.0...eigen_client-v0.9.0
[0.8.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.7.0...eigen_client-v0.8.0
[0.7.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.6.0...eigen_client-v0.7.0
[0.6.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.5.0...eigen_client-v0.6.0
[0.5.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.4.0...eigen_client-v0.5.0
[0.4.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.3.0...eigen_client-v0.4.0
[0.3.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.2.0...eigen_client-v0.3.0
[0.2.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.1.1...eigen_client-v0.2.0
[0.1.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_client-v0.1.0...eigen_client-v0.1.1
[0.1.0]: https://github.com/eigeninteractive/eigen-platform/tree/eigen_client-v0.1.0
