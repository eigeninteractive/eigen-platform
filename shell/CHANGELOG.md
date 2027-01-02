# Changelog
All notable changes to this project will be documented in this file.

## [0.13.0] - 2027-01-02
### Added
- Show optional tutorials on first launch and from Home and About. Use game artwork across the shell and link to game support from Settings.

### Changed
- BREAKING: Requires the new client replica baseline and the matching Eigen Flutter theme. Use a fresh development profile.
- Use the latest version’s typed setup form for both multiplayer and solo games.

### Fixed
- Continue startup if an optional adapter fails. Label bot seats correctly in multiplayer solo games.
- Confirm guest sign-out, use Material color pairs for clocks and results, and emphasize the primary action on sign-in and Home.
- Allow solo setup when bots require a different variant and keep creation settings fixed while submitting.

## [0.12.1] - 2027-01-01
### Fixed
- Keep Home actions and game cards reachable on short screens and with larger text. Show solo play by name and use the app title. Disable online-only starts while offline.

## [0.12.0] - 2027-01-01
### Changed
- BREAKING: Game widgets own the live and replay layout. The shell provides match commands, a shared gameplay settings sheet and forfeit confirmation.

## [0.11.5] - 2027-01-01
### Added
- Show game settings alongside shell settings and support refreshable game links with a safe way back.

## [0.11.4] - 2027-01-01
### Fixed
- Offer an app update when creating or joining a game requires newer rules.

## [0.11.3] - 2026-12-31
### Changed
- Share sign-in and guest registration across Google and email, and route from the same session state as the app.
- Display each active player’s bank independently and switch to a shared countdown during timed reactions.
- Refresh timing choices when game settings change and preserve the selected time within the new bounds.

### Fixed
- Join an invite once, keep uncertain moves unconfirmed and cache only finalized replays.

## [0.11.2] - 2026-12-31
### Fixed
- Offer a retry when browser storage cannot open, without blocking online play.
- Allow cookie sign-in when browser preferences are unavailable and preserve encoded return links.

## [0.11.1] - 2026-12-31
### Changed
- Require the release of its sibling packages in this version.

## [0.11.0] - 2026-12-31
### Changed
- Use Better Auth for explicit guest play, Google and email OTP. Preserve player identity on guest upgrades and confirm switches.
- Select optional Google and email sign-in at build time. Skip session checks on a fresh Android install.

## [0.10.1] - 2026-12-29
### Changed
- Highlight room readiness, turns and clock warnings with Expressive type and motion. Page loading indicators and the ready cue respect reduced motion.

## [0.10.0] - 2026-12-29
### Changed
- Use Flutter 3.50 and material\_ui throughout the shell, including avatar cropping and paginated lobbies.

### Fixed
- Keep refreshed lobby results and their next cursor together when an earlier request finishes late.

## [0.9.1] - 2026-11-19
### Changed
- Require the release of its sibling packages in this version.

## [0.9.0] - 2026-11-19
### Fixed
- Process purchase delivery while the signed-in app is open.

## [0.8.1] - 2026-11-18
### Changed
- Require the release of its sibling packages in this version.

## [0.8.0] - 2026-10-29
### Fixed
- Show actionable game connection failures; update navigation, image cropper and Play Billing dependencies.

## [0.7.3] - 2026-10-13
### Removed
- Drop the unused `cupertino_icons` dependency; nothing in the shell draws a Cupertino icon.

## [0.7.2] - 2026-10-12
### Changed
- Require the release of its sibling packages in this version.

## [0.7.1] - 2026-10-12
### Changed
- Require the release of its sibling packages in this version.

## [0.7.0] - 2026-10-12
### Added
- The store shows a subscription's introductory price ahead of its regular one: “Free for 1 week, then $4.99”.

### Changed
- `PlayPurchaseGateway` no longer takes `accountId`: `CommerceService` passes the signed-in account to each purchase and restore. Construct it as `PlayPurchaseGateway()`.

### Fixed
- `PlayPurchaseGateway` sells subscriptions by base plan, the `productId:basePlanId` references the Worker now uses, priced at what the plan renews at. It launches an offer — a free trial, an introductory price — only when the offer carries the `eigen-launch` tag in the Play Console (or the gateway's `launchTag`), choosing the cheapest tagged offer Play still returns. Before, whichever offer loaded last was the one bought, including developer-determined offers (win-back, retention) that Play returns to every player.
- `PlayPurchaseGateway` restores a subscription whatever plan it was bought on: every plan of the purchased product covers it, and the Worker records the plan Play reports.
- Buying another base plan of a Play subscription the account holds replaces the old purchase, as Play requires, instead of being refused as already owned. When the new price is charged is the default replacement mode the game sets in the Play Console.

## [0.6.0] - 2026-09-17
### Added
- The home screen offers to have the browser keep games played on this device, explaining what it is for before the browser asks, and only while such a game has yet to upload.
- A banner offering a reload when the replica stops answering, which in a browser is how a database whose worker has been taken away appears.

### Changed
- The app refreshes when it comes back into view (`AppLifecycleListener.onShow`) rather than whenever it regains focus, which on the web was every alt-tab and the closing of the sign-in popup; the open game reconnects on the same signal.
- On the web, the update-required action lets the newly deployed service worker take over before reloading, so the reload lands on the new build.

### Fixed
- Dismissing Google's sign-in no longer shows an error, and dismissing it while switching to an existing account keeps the guest and its data. A blocked sign-in window says to allow pop-ups.

## [0.5.0] - 2026-09-16
### Added
- Every screen opens from the device replica: the home and history lists, replays, the profile, ratings and friends render with no network and no spinner on a device that has synced before, and pull-to-refresh runs the sync pass.
- History pages older games in as the list is scrolled, from the server when the device does not hold them yet, and the home screen says how long ago the account last synced.

### Changed
- The home and history lists no longer merge games played on this device into the server's list by hand; both kinds are rows in one table and sort together.
- A server game opened offline shows the board as it was last seen and holds its controls still, instead of failing to open. A game played on this device shows no offline or reconnecting banner at all.

## [0.4.0] - 2026-09-16
### Added
- The pickers that seat a server bot mark an opponent the account's access does not include, and a refusal to seat one offers the store. The untimed picker never does: a game played on the device is not priced.

### Fixed
- The store action on a refusal no longer needs the screen that showed it to still be open.

## [0.3.0] - 2026-09-15
### Added
- `PlayPurchaseGateway`, Google Play Billing behind the `eigen_flutter` `PurchaseGateway` port: localized products, consumables for repeatable offers, restoration, the account binding Play carries as `obfuscatedAccountId`, and acknowledgement that works from durable outbox evidence after a restart. It depends on `in_app_purchase_android` rather than the `in_app_purchase` umbrella, which would also link StoreKit into every iOS build.
- `UrlLauncherCheckout`, the `CheckoutLauncher` hosted storefronts open their provider's page with.
- A store screen under settings: offers and prices, the entitlements and allowances the account holds, and restore. A refusal a purchase could lift now carries the way to lift it, and one it could not does not.
- `AppStartup` offers the launch URL and every resume to the hosted storefronts, which is how a web checkout return -- a cold start carrying a purchase -- is noticed at all.
- A "Manage subscription" action, which opens the provider's own portal for a hosted subscription and Play's subscription centre for a Play one. It appears only for an account actually holding a subscription this build's storefronts sold.

### Changed
- Preserve one game-creation identity across ambiguous transport retries, so a retry cannot create or commercially count a second game.

## [0.2.0] - 2026-09-13
### Added
- Offline play in the product: the solo picker's untimed mode starts a game on the device, home and history list on-device games alongside server ones, and replay reads a finished local game from its own record.

### Changed
- The game screen issues moves through a command port, so a game played on the device and one played on the server take the same path.
- Account deletion removes this device's local games; signing out keeps them, because they are games rather than a cache of something the server holds.
- Require `eigen_client` 0.2.0, the release that carries the local-play API this package calls.
- Require `eigen_flutter` 0.10.0, whose offline-play surface this package builds on.

### Fixed
- A game whose local record diverged now reads from the server copy and refuses commands, rather than accepting moves the server will never take.

## [0.1.1] - 2026-09-11
- Adopt `go_router` 18 and `shimmer` 4 for the Flutter 3.44 baseline.

## [0.1.0] - 2026-08-21
- Extract the complete first-party application from `eigen_flutter`, leaving
the lower package reusable beneath an application-owned root.
- Own account orchestration, profiles, friends, ratings, product persistence,
app startup, navigation, and all first-party screens and platform plugins.

[0.13.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.12.1...eigen_shell-v0.13.0
[0.12.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.12.0...eigen_shell-v0.12.1
[0.12.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.11.5...eigen_shell-v0.12.0
[0.11.5]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.11.4...eigen_shell-v0.11.5
[0.11.4]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.11.3...eigen_shell-v0.11.4
[0.11.3]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.11.2...eigen_shell-v0.11.3
[0.11.2]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.11.1...eigen_shell-v0.11.2
[0.11.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.11.0...eigen_shell-v0.11.1
[0.11.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.10.1...eigen_shell-v0.11.0
[0.10.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.10.0...eigen_shell-v0.10.1
[0.10.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.9.1...eigen_shell-v0.10.0
[0.9.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.9.0...eigen_shell-v0.9.1
[0.9.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.8.1...eigen_shell-v0.9.0
[0.8.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.8.0...eigen_shell-v0.8.1
[0.8.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.7.3...eigen_shell-v0.8.0
[0.7.3]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.7.2...eigen_shell-v0.7.3
[0.7.2]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.7.1...eigen_shell-v0.7.2
[0.7.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.7.0...eigen_shell-v0.7.1
[0.7.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.6.0...eigen_shell-v0.7.0
[0.6.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.5.0...eigen_shell-v0.6.0
[0.5.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.4.0...eigen_shell-v0.5.0
[0.4.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.3.0...eigen_shell-v0.4.0
[0.3.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.2.0...eigen_shell-v0.3.0
[0.2.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.1.1...eigen_shell-v0.2.0
[0.1.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_shell-v0.1.0...eigen_shell-v0.1.1
[0.1.0]: https://github.com/eigeninteractive/eigen-platform/tree/eigen_shell-v0.1.0
