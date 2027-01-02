# create-eigen-game

## 0.21.0

### Minor Changes

- [#223](https://github.com/eigeninteractive/eigen-platform/pull/223) [`224c347`](https://github.com/eigeninteractive/eigen-platform/commit/224c347d4a5fc3ec24dca2864b43ec81cec3fa1b) Thanks [@seenu-k](https://github.com/seenu-k)! - Start each game with a single D1 and Durable Object schema. Use new development storage when adopting this release. Fixture authors can record every seat with a bot. Set visiblePending on action fixtures when the acting player sees only some of the required seats.
  
  Use the scaffold's hourly commerce cron alongside daily maintenance. Failed daily maintenance passes report a failed scheduled invocation after independent work finishes. Operator responses disable caching. Authenticated webhooks and hosted checkouts now persist follow-up work in D1. Stripe, Razorpay and Play recover missed changes through provider APIs. Custom adapters should split webhook authentication from resolution, replace batch reconciliation with individual refreshes and provide recovery feeds where available. Play refunds without revocation keep access.
  
  The local launcher uses the loopback port from `BETTER_AUTH_URL`. Generate pull request checks separately from automatic Play uploads. Run `add workflows` followed by `add play-release` when ready to ship. Configure push, Analytics and Crashlytics independently, all disabled by default.
  
  Scaffolded projects require branding.json for Flutter, Android and the Worker. Doctor and deploy check it before continuing. Use eigen assets generate, check and screenshots to maintain artwork and capture fixed positions. Enable the site for /support alongside the legal pages. Add plain-text privacy disclosures with site.legal.dataPractices. Add /support to Wrangler's Worker-first routes and the Workbox navigation denylist in existing games. Check local Android links with eigen dev doctor --links.
  
  Use Hono 5 with Zod OpenAPI 1.8 and OpenSkill 5.2. Game and commerce request limits cover the collection and its subpaths once. Teammates must return the same placement. The kernel’s displayRating now accepts a Rating object and uses OpenSkill’s ordinal estimate with the same point scale. The standard Clack organization prompt shows the game suffix in the question. The testkit loads TypeScript contracts with tsx 4.23.18.
  
  Configure the Worker once with createEngine and export its worker and GameDO. Use createTestEngine from server/testing in local test workers. Import custom payment provider contracts from server/commerce-kit and schema inspection from rules/schema. Timing defaults to untimed, rating to unrated and bot compatibility to unrestricted. Set expected.clientValid in shared fixtures when only full state reveals an illegal move.

### Patch Changes

- Use eigen_codegen ^0.5.0, eigen_flutter ^0.24.0, eigen_shell ^0.13.0, eigen_firebase ^0.10.0 in new games.

## 0.20.4

### Patch Changes

- Use eigen_shell ^0.12.1 in new games.

## 0.20.3

### Patch Changes

- [#215](https://github.com/eigeninteractive/eigen-platform/pull/215) [`7fed862`](https://github.com/eigeninteractive/eigen-platform/commit/7fed862817e9b3c5bbefa2e344bb501a596a7203) Thanks [@seenu-k](https://github.com/seenu-k)! - Wrap the starter board in MatchScaffold for navigation, clocks and replay.

- Use eigen_flutter ^0.23.0, eigen_shell ^0.12.0, eigen_firebase ^0.9.5 in new games.

## 0.20.2

### Patch Changes

- [#213](https://github.com/eigeninteractive/eigen-platform/pull/213) [`dcd720a`](https://github.com/eigeninteractive/eigen-platform/commit/dcd720aa094b715af76a26ed46a2e91f6bf34b13) Thanks [@seenu-k](https://github.com/seenu-k)! - Declare optional account preferences on the game module and sync per-field edits across devices. Apply the new D1 migration before deploying the Worker.
  
  Record private views and seeded bot replies with `transcriptFixtureCase`. Use `writeTwinFixture` in place of `writeRngFixture` for all fixture kinds. The starter board now demonstrates results and replay.

- Use eigen_codegen ^0.4.1, eigen_flutter ^0.22.0, eigen_shell ^0.11.5, eigen_firebase ^0.9.4 in new games.

## 0.20.1

### Patch Changes

- Use eigen_shell ^0.11.4 in new games.

## 0.20.0

### Minor Changes

- [#209](https://github.com/eigeninteractive/eigen-platform/pull/209) [`2b3d48b`](https://github.com/eigeninteractive/eigen-platform/commit/2b3d48b5bc1baf23686de94aa6ce6569411978e0) Thanks [@seenu-k](https://github.com/seenu-k)! - Return `next` or `outcome` from each state transition. Use `turn`, `collect`, `open` and `continueWith` for required moves, simultaneous answers and optional claims. Collections preserve their deadline across submissions and can run independent player banks. Read `data.type` in `applyLifecycle` and `data.expired` on timeout. Game summaries expose only the caller's outstanding response. Regenerate the client and update local rules together.
  
  Keep playerLimits, timingOptions, ratingPool and botSeatable as functions on both platforms. Regenerate Dart payloads to use the typed board context for each rules version. Use the shared timingOptions fixture to compare clock modes and bounds.
  
  Page frame history using latestVersion and finalize replays only after finish delivery. Repair delayed rosters independently, retry interrupted finishes and recheck inactivity before cleanup. Apply the D1 migration before deploying.
  
  Use a discriminated union for tagged actions. Import only Worker configuration and adapters from the server entry point. Low-level D1 writers, object messages and the unused analysis commerce vocabulary have been removed from the public API. Generated projects pin the CLI that supplies development and deployment commands.

### Patch Changes

- Use eigen_codegen ^0.4.0, eigen_flutter ^0.21.0, eigen_shell ^0.11.3, eigen_firebase ^0.9.3 in new games.

## 0.19.2

### Patch Changes

- [#205](https://github.com/eigeninteractive/eigen-platform/pull/205) [`d363ce1`](https://github.com/eigeninteractive/eigen-platform/commit/d363ce18bde8fa54b05ef78d3c05c7f3fe6a8825) Thanks [@seenu-k](https://github.com/seenu-k)! - Separate browser and native credentials, limit repeated email verification attempts across resends, and harden browser headers and offline navigation.

- Use eigen_flutter ^0.20.2, eigen_shell ^0.11.2, eigen_firebase ^0.9.2 in new games.

## 0.19.1

### Patch Changes

- [#202](https://github.com/eigeninteractive/eigen-platform/pull/202) [`5e561f5`](https://github.com/eigeninteractive/eigen-platform/commit/5e561f59a43521023976b00e89189d6f03290552) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_flutter` ^0.20.1
  - `eigen_shell` ^0.11.1
  - `eigen_firebase` ^0.9.1

## 0.19.0

### Minor Changes

- [#197](https://github.com/eigeninteractive/eigen-platform/pull/197) [`02e9609`](https://github.com/eigeninteractive/eigen-platform/commit/02e9609ac52cd8b87196f91aa026d919b089c68c) Thanks [@seenu-k](https://github.com/seenu-k)! - Use Better Auth for explicit guest sign-in, Google and email OTP. This breaking release requires a fresh database and matching app shell. Generated games include a credential-free local launcher, practice bot and development inbox. Firebase becomes optional for notifications and telemetry.

### Patch Changes

- [#199](https://github.com/eigeninteractive/eigen-platform/pull/199) [`25c0612`](https://github.com/eigeninteractive/eigen-platform/commit/25c06127ceb1519ad7188bc4b4b3b7200ae062d3) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_flutter` ^0.20.0
  - `eigen_shell` ^0.11.0
  - `eigen_firebase` ^0.9.0

## 0.18.1

### Patch Changes

- [#192](https://github.com/eigeninteractive/eigen-platform/pull/192) [`91fd041`](https://github.com/eigeninteractive/eigen-platform/commit/91fd041e09fd63de8c0ef5482e225d080e5959fd) Thanks [@seenu-k](https://github.com/seenu-k)! - Update OpenSkill and the HTTP validation dependencies. New games use TypeScript 7.1, Biome 2.6.12 and the Material 3 Expressive score style.

- [#193](https://github.com/eigeninteractive/eigen-platform/pull/193) [`1620752`](https://github.com/eigeninteractive/eigen-platform/commit/16207528ceb8345885567a3cb531b32e451214d4) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_flutter` ^0.19.1
  - `eigen_shell` ^0.10.1
  - `eigen_firebase` ^0.8.1

## 0.18.0

### Minor Changes

- [#180](https://github.com/eigeninteractive/eigen-platform/pull/180) [`6d3472f`](https://github.com/eigeninteractive/eigen-platform/commit/6d3472f66672a7de977def33b943da5b945bc459) Thanks [@seenu-k](https://github.com/seenu-k)! - Generate Flutter 3.50 apps with the standalone Material library and Android compile SDK 37 for notifications. Align the generated Worker tooling with the platform's Vitest and Wrangler versions.

### Patch Changes

- [#183](https://github.com/eigeninteractive/eigen-platform/pull/183) [`966cc47`](https://github.com/eigeninteractive/eigen-platform/commit/966cc4743db746929b9d0de351324336c3fb07cd) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_codegen` ^0.3.0
  - `eigen_flutter` ^0.19.0
  - `eigen_shell` ^0.10.0
  - `eigen_firebase` ^0.8.0

## 0.17.13

### Patch Changes

- [#168](https://github.com/eigeninteractive/eigen-platform/pull/168) [`703d788`](https://github.com/eigeninteractive/eigen-platform/commit/703d788050fdc140cb8b5223b68b311f6099e623) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_flutter` ^0.18.1
  - `eigen_shell` ^0.9.1
  - `eigen_firebase` ^0.7.3

## 0.17.12

### Patch Changes

- [#165](https://github.com/eigeninteractive/eigen-platform/pull/165) [`70dfc4e`](https://github.com/eigeninteractive/eigen-platform/commit/70dfc4e2bcd07334bc2d0bf7a71d6eaeb753e6b3) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_flutter` ^0.18.0
  - `eigen_shell` ^0.9.0
  - `eigen_firebase` ^0.7.2

## 0.17.11

### Patch Changes

- [#160](https://github.com/eigeninteractive/eigen-platform/pull/160) [`772fcea`](https://github.com/eigeninteractive/eigen-platform/commit/772fcea9231653e1894a0ae339022fbac0a09fe8) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_flutter` ^0.17.1
  - `eigen_shell` ^0.8.1
  - `eigen_firebase` ^0.7.1

## 0.17.10

### Patch Changes

- [#157](https://github.com/eigeninteractive/eigen-platform/pull/157) [`f8820e7`](https://github.com/eigeninteractive/eigen-platform/commit/f8820e7bc5dd4bb62168fc17ea4bdcef4f9829ca) Thanks [@seenu-k](https://github.com/seenu-k)! - Adopt Drizzle ORM and Kit 1.0.0-rc.5 with fresh D1 and SQLite Durable Object migration baselines. Use table-level snake-case naming and explicit primary-key nullability. Wrangler and the scaffolder consume the nested D1 migrations directly; disposable development databases must be recreated, with no legacy migration adapter.

## 0.17.9

### Patch Changes

- [#155](https://github.com/eigeninteractive/eigen-platform/pull/155) [`69cbaa2`](https://github.com/eigeninteractive/eigen-platform/commit/69cbaa255988dc139980c156b6c65ef17412bc77) Thanks [@seenu-k](https://github.com/seenu-k)! - Update jose and validate Google Pub/Sub private claims from the verified JWT payload without weakening runtime checks. Move server and scaffold compilation to TypeScript 7 with the repaired tsdown declaration generator, update Cloudflare tooling, and regenerate Worker types.
  
  Generated apps use Flutter 3.47.9 / Dart 3.13.7, including certificate-store security fixes and the workspace native-assets test fix. Keep scaffold dependencies and Biome configuration aligned with the platform's validated toolchain.

## 0.17.8

### Patch Changes

- [#147](https://github.com/eigeninteractive/eigen-platform/pull/147) [`9ccdb0e`](https://github.com/eigeninteractive/eigen-platform/commit/9ccdb0ee5d64b85f6a32a1d02b488f70bc8a5bbe) Thanks [@seenu-k](https://github.com/seenu-k)! - Return complete sessions projected for the authenticated recipient on every accepted command, including starts and offline bot transitions. Preserve outcomes on rating transitions so HTTP, socket and cold reads agree at the same sequence. Remove the redundant solo-start read.
  
  Update scaffold dependencies, use Workbox's supported Node build API without the vulnerable CLI watcher dependency, and let Pub resolve the Firebase Core version compatible with the selected adapter.

- [#150](https://github.com/eigeninteractive/eigen-platform/pull/150) [`fd29ed0`](https://github.com/eigeninteractive/eigen-platform/commit/fd29ed098911fd9af849afe788122fb6e6c36a82) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_codegen` ^0.2.0
  - `eigen_flutter` ^0.17.0
  - `eigen_shell` ^0.8.0
  - `eigen_firebase` ^0.7.0

## 0.17.7

### Patch Changes

- [#145](https://github.com/eigeninteractive/eigen-platform/pull/145) [`9080e1c`](https://github.com/eigeninteractive/eigen-platform/commit/9080e1ccb9cc351b6abdb883542c54a4c968ae85) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_shell` ^0.7.3

## 0.17.6

### Patch Changes

- [#138](https://github.com/eigeninteractive/eigen-platform/pull/138) [`e3ca3b3`](https://github.com/eigeninteractive/eigen-platform/commit/e3ca3b3bfa32303c2d0d449c6ae62303e9dfdf5f) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_flutter` ^0.16.0
  - `eigen_shell` ^0.7.2
  - `eigen_firebase` ^0.6.0

## 0.17.5

### Patch Changes

- [#134](https://github.com/eigeninteractive/eigen-platform/pull/134) [`eb353c6`](https://github.com/eigeninteractive/eigen-platform/commit/eb353c682df66e975ab745c55c8e9803b6518ebc) Thanks [@seenu-k](https://github.com/seenu-k)! - Move the test toolchain to Vitest 5. `@eigeninteractive/testkit` now peers on `vitest` `^5.0.0`, so a game upgrading it upgrades Vitest in the same step, and the Workers Vitest integration is `@cloudflare/vitest-plugin`, the new name for `@cloudflare/vitest-pool-workers`.
  
  Raise dependency floors to the October releases: `zod` 4.6.6, which checks array, set and map size limits before parsing their elements, plus `hono` 4.13.13 and `drizzle-orm` 0.45.4 in the server, and `@clack/core` 1.5.1 and `@clack/prompts` 1.8.1 in the scaffolder.
  
  A scaffolded game now pins Biome 2.5.15 with `noFloatingPromises` and `noMisusedPromises` turned on, requires Wrangler 4.149, Vitest 5 and Zod 4.6.6, enables Workers Issues in its `wrangler.jsonc`, adds `firebase_core` 4.15.0 to the app, and its release workflow uses `actions/setup-java@v6`, matching the other actions it tracks by major version.

## 0.17.4

### Patch Changes

- [#130](https://github.com/eigeninteractive/eigen-platform/pull/130) [`2c94c20`](https://github.com/eigeninteractive/eigen-platform/commit/2c94c20b778ae2bee3a11cc293c94b5dfbf4dea7) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_flutter` ^0.15.1
  - `eigen_shell` ^0.7.1
  - `eigen_firebase` ^0.5.2

## 0.17.3

### Patch Changes

- [#127](https://github.com/eigeninteractive/eigen-platform/pull/127) [`eb53418`](https://github.com/eigeninteractive/eigen-platform/commit/eb534187be6a941eee280ad06d7ede79f115a053) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_flutter` ^0.15.0
  - `eigen_shell` ^0.7.0
  - `eigen_firebase` ^0.5.1

## 0.17.2

### Patch Changes

- [#113](https://github.com/eigeninteractive/eigen-platform/pull/113) [`fc6286b`](https://github.com/eigeninteractive/eigen-platform/commit/fc6286be453dc6323febe93cae14180b118e92fe) Thanks [@seenu-k](https://github.com/seenu-k)! - Pin `tmp` to `0.2.7` in a scaffolded game, for both npm (`overrides`) and pnpm (`pnpm-workspace.yaml`). `workbox-cli` pulls it in transitively through `inquirer` and `external-editor`, pinned at `^0.0.33`, a range that excludes the fixed version.

## 0.17.1

### Patch Changes

- [#110](https://github.com/eigeninteractive/eigen-platform/pull/110) [`d598f35`](https://github.com/eigeninteractive/eigen-platform/commit/d598f350909e1bf734ac1012d65097921883dc63) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_flutter` ^0.14.0
  - `eigen_shell` ^0.6.0
  - `eigen_firebase` ^0.5.0

## 0.17.0

### Minor Changes

- [#108](https://github.com/eigeninteractive/eigen-platform/pull/108) [`201e66a`](https://github.com/eigeninteractive/eigen-platform/commit/201e66a5eb8a5f1170c03a1cefb69111afe7cab3) Thanks [@seenu-k](https://github.com/seenu-k)! - A scaffolded game's web app opens offline from its first visit, and updates cleanly (decision 0014).
  
  - `build:web` finishes by generating the service worker with Workbox (`workbox generateSW workbox-config.cjs`), which precaches the whole build. `workbox-cli` is a root dev dependency, and the generated CI installs the root and runs `build:web`. The hand-written `web/eigen_offline_sw.js` is gone.
  - `web/flutter_bootstrap.js` starts Flutter without waiting for either service worker, and keeps the CDN files a first visit loads for offline use.
  - `web/sqlite3.wasm` and `web/drift_worker.js` are gone: `eigen_flutter` ships drift's web runtime itself.
  - The messaging worker loads the Firebase JS SDK version `firebase_core_web` is tested against, 12.19.0.
  
  Migrating an existing game: delete `app/web/sqlite3.wasm`, `app/web/drift_worker.js`, and `app/web/eigen_offline_sw.js`; copy `workbox-config.cjs`, `app/web/flutter_bootstrap.js`, and the `build:web` script from a fresh scaffold; add `workbox-cli` to the root's dev dependencies; and add every route in the Worker's `run_worker_first` that it renders itself to `navigateFallbackDenylist`.

## 0.16.2

### Patch Changes

- [#105](https://github.com/eigeninteractive/eigen-platform/pull/105) [`ab1ab8b`](https://github.com/eigeninteractive/eigen-platform/commit/ab1ab8b7f7b9971bd0b919c2d78ba6de2d99080f) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_flutter` ^0.13.0
  - `eigen_shell` ^0.5.0
  - `eigen_firebase` ^0.4.0

## 0.16.1

### Patch Changes

- [#99](https://github.com/eigeninteractive/eigen-platform/pull/99) [`12342ab`](https://github.com/eigeninteractive/eigen-platform/commit/12342ab87667ce5525a65c88e819610192da1f47) Thanks [@eigen-release](https://github.com/apps/eigen-release)! - Install the newly released Dart packages in a scaffolded app.
  
  - `eigen_flutter` ^0.12.0
  - `eigen_shell` ^0.4.0
  - `eigen_firebase` ^0.3.2

## 0.16.0

### Minor Changes

- [#93](https://github.com/eigeninteractive/eigen-platform/pull/93) [`927376a`](https://github.com/eigeninteractive/eigen-platform/commit/927376a33b67f6aa598fe316597246ea341b9fd8) Thanks [@seenu-k](https://github.com/seenu-k)! - Scaffold the 0.8.x engine line against the Flutter packages that speak it:
  `eigen_flutter ^0.11.0` and `eigen_shell ^0.3.0`.
  
  The wire-pairing gate in `scaffold-e2e.mjs` turned red the minute
  `eigen_flutter 0.11.0` reached pub.dev constraining `eigen_api ^0.8.0`, which
  is what it is for. Until a shell speaking 0.8.x existed there was nothing to
  compare a `^0.10.0` pin against, and the gate said so in a notice rather than
  failing; the moment one shipped, the pin became knowably stale.
  
  `eigen_shell` moves with it rather than separately: `0.3.0` constrains
  `eigen_flutter ^0.11.0`, and pre-1.0 `^0.2.0` cannot reach it.

## 0.15.2

### Patch Changes

- [#82](https://github.com/eigeninteractive/eigen-platform/pull/82) [`80c97e7`](https://github.com/eigeninteractive/eigen-platform/commit/80c97e7ab1542a86b2d7929b1b1ca421835c0002) Thanks [@seenu-k](https://github.com/seenu-k)! - Install `eigen_shell` 0.2.0 and `eigen_firebase` 0.3.0 in a newly scaffolded
  project, and check every floor against the registry from now on.
  
  Both packages released with offline play, and the scaffolder's floors still
  named the lines they had left, so a fresh project installed a shell two lines
  behind the templates written against it.
  
  `scaffold-e2e.mjs` already refused to let `flutterClientVersion` go stale, but
  only through the wire pairing, which `eigen_shell`, `eigen_firebase` and
  `eigen_codegen` cannot answer: they carry no `eigen_api` constraint. Every floor
  the scaffolder emits is now compared with the newest published line of the
  package it names, which has no window where it is expected to be red — while a
  release is in flight pub.dev still serves the line the floor names.

## 0.15.1

### Patch Changes

- [#76](https://github.com/eigeninteractive/eigen-platform/pull/76) [`6a64dae`](https://github.com/eigeninteractive/eigen-platform/commit/6a64dae79503272920891cdb9b1a27245f27037c) Thanks [@seenu-k](https://github.com/seenu-k)! - Pair a newly scaffolded project with `eigen_flutter` 0.10.0.
  
  The scaffolded worker already takes engine `^0.7.0`, but the app overlay still
  pinned `eigen_flutter ^0.9.0`, which resolves `eigen_api` on the 0.6.x wire. A
  project generated from `create-eigen-game@0.15.0` therefore gets two halves that
  speak different engines, and the scaffold's own `local_rules.dart` calls
  `GameRules.local`, which does not exist before 0.10.0.
  
  This is the follow-up patch a Flutter line move structurally costs: the floor
  names a *published* `eigen_flutter`, and `eigen_flutter` publishes at the end of
  the release chain, after the npm packages this scaffolder ships beside, so there
  is no 0.10.0 to point at until the chain has finished.

## 0.15.0

### Minor Changes

- [#67](https://github.com/eigeninteractive/eigen-platform/pull/67) [`d43e097`](https://github.com/eigeninteractive/eigen-platform/commit/d43e097e801366366c2c304b8e029686a0ac0337) Thanks [@seenu-k](https://github.com/seenu-k)! - Regenerate the scaffolded worker's `game-contract.json` and counter example
  fixtures to cover the new `initialState`, `lifecycle`, and `transcript` twin-fixture
  kinds, keeping a freshly scaffolded project's contract in sync with
  `@eigeninteractive/testkit`.

## 0.14.3

### Patch Changes

- [#52](https://github.com/eigeninteractive/eigen-platform/pull/52) [`2997ae1`](https://github.com/eigeninteractive/eigen-platform/commit/2997ae14d88f2131bda4b4a5b5e0f32077dad749) Thanks [@dependabot](https://github.com/apps/dependabot)! - Support the latest Clack prompts release while preserving explicit cancellation handling.

## 0.14.2

### Patch Changes

- [`d82b0d0`](https://github.com/eigeninteractive/eigen-platform/commit/d82b0d08eb50b54d6f0a2aaa12efe9d25d5650e9) Thanks [@seenu-k](https://github.com/seenu-k)! - Approve the required esbuild and workerd install scripts and decline fsevents'
  unnecessary fallback build in generated npm projects, keeping scaffolding
  warning-free on npm 11 and compatible with npm 12's default-deny install
  policy.

## 0.14.1

### Patch Changes

- [`c9512f0`](https://github.com/eigeninteractive/eigen-platform/commit/c9512f06e61a30cd2f8e3413be6789e35a160872) Thanks [@seenu-k](https://github.com/seenu-k)! - Pin generated projects to the Biome version their configuration schema targets,
  so a fresh install stays deterministic and does not report a schema mismatch.

## 0.14.0

### Minor Changes

- [`46f8698`](https://github.com/eigeninteractive/eigen-platform/commit/46f8698fb3f972cf00eb26692dd695bcae0bb162) Thanks [@seenu-k](https://github.com/seenu-k)! - Scaffold the complete first-party app from `eigen_shell`, compose Firebase as
  an optional initializer, and keep game rules and rendering on the embeddable
  `eigen_flutter` contract.

## 0.13.1

### Patch Changes

- [`121392a`](https://github.com/eigeninteractive/eigen-platform/commit/121392a99c6195ee4d95c0c0b3e3d46a9e7ff6e5) Thanks [@seenu-k](https://github.com/seenu-k)! - Scaffold Firebase through the optional `eigen_firebase` adapter package. New
  apps keep Eigen server configuration in `EngineConfig`, pass Firebase values to
  `FirebaseAdapterConfig`, and opt into release-only telemetry explicitly.

## 0.13.0

### Minor Changes

- [`e8be483`](https://github.com/eigeninteractive/eigen-platform/commit/e8be48352e5e6408ebb4bd05d7d0c00a162ec12e) Thanks [@seenu-k](https://github.com/seenu-k)! - Build on TypeScript 6, and generate declarations with `tsc` instead of `tsup`.
  
  The whole repository is now on TypeScript 6.0.x — the engine packages, the
  scaffolder, the documentation site, and the `tsconfig.json` a scaffolded project
  ships. The server workspace had been left on 5.9 with nothing recording why, and
  the reason turned out not to be our code at all.
  
  `tsup`'s declaration step injects `baseUrl` unconditionally
  (`dist/rollup.js`: `baseUrl: compilerOptions.baseUrl || "."`). TypeScript 6
  reports that as deprecated and fails the build with `TS5101`, for a setting no
  config here sets; TypeScript 7 removes it altogether. Both are open upstream
  against the latest release — egoist/tsup#1388 and [#1389](https://github.com/eigeninteractive/eigen-platform/issues/1389) — and `tsup` has had no
  publish since 2025-11, with its author recommending `tsdown` instead. So the fix
  could not come from a version bump.
  
  Declarations now come from `tsc -p tsconfig.build.json` per package, which honours
  the repository's own configuration and injects nothing. That removed the
  repo-wide `ignoreDeprecations: "6.0"` an earlier attempt needed, which would have
  silenced every other 6.0 deprecation as collateral. `tsup` keeps building the
  JavaScript, where it is not in TypeScript's way.
  
  For consumers the published types are equivalent, with one visible difference:
  `dist` now carries a declaration file per module rather than one bundled
  `index.d.ts`. Both are covered by `files`, both resolve under Node and bundler
  resolution because the sources already use explicit `.js` specifiers, and the
  generated TypeScript reference improves as a side effect — cross-package types
  now cite `kernel/dist/ratings.d.ts` rather than a line number inside a bundle.
  Declaration maps are no longer published, since they pointed at `src`, which
  `files` does not ship.

## 0.12.1

### Patch Changes

- [`4e64633`](https://github.com/eigeninteractive/eigen-platform/commit/4e6463309479f7f14c41c17ef09951e1325f803e) Thanks [@seenu-k](https://github.com/seenu-k)! - Raise the scaffolded Flutter shell to `eigen_flutter ^0.7.0`, so both halves of a
  new project speak the same wire.
  
  0.12.0 shipped pairing a `^0.5.0` worker with a 0.6.0 shell, which resolves
  `eigen_api` 0.4.1 -- the 0.4.x wire. That project does not work and does not even
  compile: the 0.5 contract renamed `clientSchemaVersion` to
  `clientSchemaVersions` and requires `Idempotency-Key`, and the app overlay's
  generated `rules.dart` implements `playerLimits` returning a `PlayerLimits`,
  which does not exist before `eigen_flutter` 0.7.0.
  
  This could not have been fixed in the release that caused it. The floor names a
  published `eigen_flutter`, and `eigen_flutter` publishes at the end of the
  release chain, after the npm packages the scaffolder ships beside -- so when the
  engine crossed to 0.5.x there was no 0.7.0 to point at yet. A Flutter line move
  costs a follow-up scaffolder patch, and `scripts/scaffold-e2e.mjs` is what
  refuses to let it be forgotten: it resolves both halves against the real
  registries and compares the wire lines they land on.

## 0.12.0

### Minor Changes

- [`e7b6bf3`](https://github.com/eigeninteractive/eigen-platform/commit/e7b6bf35c976412681e15fd921df2c89bb1a96d1) Thanks [@seenu-k](https://github.com/seenu-k)! - Scaffold a game that declares its own seat range, against the 0.5 engine.
  
  A generated project now implements `playerLimits` on both sides of the twin —
  `templates/worker/src/module/v1.ts` and the app overlay's
  `lib/game/v1/rules.dart.template` — and its `game-contract.json` and counter
  fixtures are regenerated to match. The Dart overlay also stops passing
  `GameCreationSpec.minPlayers`/`maxPlayers`, which no longer exist.
  
  The emitted engine range moves with it. The scaffolder emits a caret range built
  from its own `@eigeninteractive/server` devDependency, which is the version CI
  typechecked the templates against, so this release is what pairs the new
  templates with the engine that has the hook they implement. Without it, npm would
  keep serving templates typechecked against 0.4.x alongside an engine line that
  requires `playerLimits` of every `GameRules`.

## 0.11.1

### Patch Changes

- [#2](https://github.com/eigeninteractive/eigen-platform/pull/2) [`55f0ac8`](https://github.com/eigeninteractive/eigen-platform/commit/55f0ac878338a0141ba4e7f2ddb702f2a1a2ab75) Thanks [@seenu-k](https://github.com/seenu-k)! - Point package source, issue, changelog, and release metadata at the unified
  `eigen-platform` repository. Runtime behavior is unchanged.

## 0.11.0

### Minor Changes

- [#62](https://github.com/eigeninteractive/eigen-server/pull/62) [`e8c537f`](https://github.com/eigeninteractive/eigen-server/commit/e8c537fd29bc0d8a6d0d252c41bd411692dab298) Thanks [@seenu-k](https://github.com/seenu-k)! - Install `eigen_flutter@^0.6.0` into the app half, matching the engine's 0.4.x line.
  
  This is a required pairing rather than an improvement. The 0.4.x engine takes
  `cursor` as an opaque string and returns `nextCursor` on every paged response,
  and `eigen_flutter` 0.6.0 is the first shell that pins `eigen_api: ^0.4.0` and
  can read it. Everything below pins `eigen_api: ^0.3.0` or older, so a scaffold
  left on `^0.4.1` installed the engine's current line beside a shell that could
  not read a single paged list from it: it resolved, it compiled, and then the
  lobby and the history screen were empty. 0.5.0 is skipped for the same reason,
  being a web-design release that still speaks the 0.3.x wire.
  
  Closes the window opened by the engine's own 0.4.0 release: because
  `updateInternalDependencies` republishes this package whenever the engine
  version moves, the scaffolder had already gone out pairing a 0.4.x worker with a
  0.4.1 shell.

## 0.10.2

### Patch Changes

- [#58](https://github.com/eigeninteractive/eigen-server/pull/58) [`d9916de`](https://github.com/eigeninteractive/eigen-server/commit/d9916de6adb0a882bb40bac2d34b6ea6f9807a35) Thanks [@seenu-k](https://github.com/seenu-k)! - Give the three edits into files the scaffolder does not own one shared whitespace
  rule, and write down the doctrine they follow.
  
  `enableAndroidCoreLibraryDesugaring`, `enableAndroidReleaseSigning` and
  `configureLauncherIconsAndSplash` each append a block to a file `flutter create`
  produced. All three normalised newlines themselves, with two different answers,
  so the desugaring block got a blank line before it and the other two did not: in
  a generated project the two Gradle blocks ended up flush against each other.
  `appendBlock` now owns that and nothing else, one blank line before and one
  newline after, with the block constants carrying neither, and the scaffold test
  pins the separation rather than only the contents.
  
  No behavioural change beyond the whitespace of generated `build.gradle.kts` and
  `pubspec.yaml`. A comment claiming the release-signing block still prepends a
  Kotlin `import` was also stale, describing an edit removed when it broke under
  AGP 9, and said the opposite of the rule it sat next to.
  
  MAINTAINERS.md gains **Editing files the scaffolder does not own**: append never
  insert, why every block is recognised by a content probe on its own payload, and
  why FlutterFire's `// START:`/`// END:` marker comments are deliberately not
  copied. Those markers are attribution rather than machinery, never read back by
  `flutterfire_cli` itself, and an append needs no anchor; the one condition that
  would earn a marker pair is a block whose content must be found and replaced on a
  later run, which is an upgrade command's problem and not one that exists yet. It
  also records that configuration values are assigned into declared slots instead,
  and the JSON-versus-JSONC rule that governs how.

## 0.10.1

### Patch Changes

- [#56](https://github.com/eigeninteractive/eigen-server/pull/56) [`ede5342`](https://github.com/eigeninteractive/eigen-server/commit/ede534238b8c3dac07c4a55f5c7a846ffc2a5aab) Thanks [@seenu-k](https://github.com/seenu-k)! - Scaffold an optional `AUTH_DOMAIN`.
  
  Web sign-in runs through Firebase's popup, which loads
  `https://<authDomain>/__/auth/handler`, so Google's account chooser reads "Sign
  in to continue to my-project.firebaseapp.com". `app-config.json` now carries an
  `AUTH_DOMAIN` key and `main.dart` passes it to `EngineConfig.authDomain`. The
  pinned `eigen_flutter` floor moves to `^0.4.1` for that parameter: additive, so
  a patch pre-1.0, but the floor has to rise or a scaffold could resolve 0.4.0 and
  fail to compile.
  
  Empty is the scaffolded value and the right answer for almost every game: it
  leaves sign-in on the Firebase project's own domain, which works everywhere and
  needs no Firebase Hosting. Setting it is cosmetic and web-only, and it is not
  `APP_HOST`: the value must be a Firebase Hosting domain, a sibling of the
  Worker's host rather than the host itself.

## 0.10.0

### Minor Changes

- [#53](https://github.com/eigeninteractive/eigen-server/pull/53) [`a83a744`](https://github.com/eigeninteractive/eigen-server/commit/a83a744b0a02d13545ec77291c9d88e17c87ffd6) Thanks [@seenu-k](https://github.com/seenu-k)! - Generated apps now install `eigen_flutter@^0.4.0`, the first shell that speaks the engine's session-snapshot wire.
  
  This pin is usually only an improvement deferred until a human confirms the templates still compile, but not this time. A scaffold writes both halves of a project, and the worker half is this repository's own line, so the shell it installs has to read that line's socket. Every published `eigen_flutter` 0.3.x constrains `eigen_api: ^0.2.0`, which cannot decode a 0.3.x engine's session at all, so a scaffold left on the old pin would resolve cleanly, compile cleanly, and then fail to render a game on first run.
  
  The **Scaffolded project builds** job asserts both halves of the claim, and this is exactly the release where the two come apart: `flutter analyze` and `flutter test` cover the Dart API, which never broke here (the templates read `GameContentContext`, and 0.4.0 only added a field to it), while the `eigen_api` line check off the generated `pubspec.lock` covers the wire, which is the half that did.

## 0.9.3

### Patch Changes

- [#51](https://github.com/eigeninteractive/eigen-server/pull/51) [`e140da5`](https://github.com/eigeninteractive/eigen-server/commit/e140da5ee5f916a4a763b17c9dc338cb836484b6) Thanks [@seenu-k](https://github.com/seenu-k)! - A scaffolded game now ships the local inspector wired up: `pnpm inspect games`, `pnpm inspect game <id|code>`, `pnpm inspect do`.
  
  One line makes it work. The `inspect` script points at `eigen-inspect`, which the testkit already installs as a `devDependency`, and which reads the local `.wrangler` databases through Node's built-in `node:sqlite`, so there is nothing to install and no native build to approve.

- [#51](https://github.com/eigeninteractive/eigen-server/pull/51) [`8c7d54e`](https://github.com/eigeninteractive/eigen-server/commit/8c7d54eefd3920a4e0839064b15bc4e2a0e769bf) Thanks [@seenu-k](https://github.com/seenu-k)! - `test:watch` now reruns when you edit only a fixture. It did not before, and the failure was silent: you saved a case, nothing happened, and the suite you were watching kept reporting the last result.
  
  The cause is that `twinFixtureTests` reads fixtures with `readFileSync` at collect time, so they are not in Vite's module graph. Vitest looks a changed path up in that graph, finds nothing, checks whether the file is itself a test file, and reruns nothing. Fixture JSON was never even watched, since Vitest only adds paths outside the graph to its watcher when a trigger glob names them.
  
  A scaffold therefore now ships `server/vitest.config.mts` carrying one option:
  
  ```ts
  forceRerunTriggers: [...configDefaults.forceRerunTriggers, "**/src/module/fixtures/**/*.json"],
  ```
  
  This is what `forceRerunTriggers` is for. Vitest's own defaults use it for `package.json` and the config files, which are read outside the graph for the same reason, and it appends `setupFiles` and `snapshotSerializers` to the same list.
  
  Two things worth keeping if you edit the file. Spread the defaults rather than replacing them, because config resolution is a shallow merge and a bare array quietly stops manifest and config edits from triggering a rerun. And leave the trigger off any `@cloudflare/vitest-pool-workers` project you add later: a match reruns the whole suite, which costs nothing for pure-Node tests and is not free for workerd, where a fixture cannot change the result anyway.

## 0.9.2

### Patch Changes

- [#50](https://github.com/eigeninteractive/eigen-server/pull/50) [`96438c4`](https://github.com/eigeninteractive/eigen-server/commit/96438c450d481db74f40fed4e32f9690a7938294) Thanks [@seenu-k](https://github.com/seenu-k)! - A scaffold now fills in the deployment values it already knows, instead of leaving four empty strings for the reader to chase.
  
  - `app-config.json` ships with `API_BASE_URL` pointing at `http://localhost:8787`, so `pnpm dev` and `flutter run` agree with nothing edited.
  - `FIREBASE_PROJECT_ID` is written into `server/wrangler.jsonc` from the project FlutterFire recorded, and `GOOGLE_WEB_CLIENT_ID` into `app-config.json` from the OAuth client Firebase created for it. Left empty, as `FIREBASE_PROJECT_ID` was before, every authenticated request answers 500.
  
  The writing belongs to `eigen_flutter`'s `configure_firebase`, which this now invokes as `--worker ../server`, and which the generated `firebase:configure` script passes too. One implementation, so a project configured by re-running that command ends up exactly where a freshly scaffolded one does. It needs an `eigen_flutter` new enough to accept `--worker`.
  
  What is left is what genuinely cannot be derived, and the closing summary lists exactly that: the Google sign-in provider when it is off, since the OAuth client does not exist until somebody enables it in the console, and `FIREBASE_VAPID_KEY`, which is a Web Push certificate the Firebase CLI does not serve. `WEB_APP_ORIGIN` was already defaulted to the port the scaffold trusts.

## 0.9.1

### Patch Changes

- [#46](https://github.com/eigeninteractive/eigen-server/pull/46) [`61ab4aa`](https://github.com/eigeninteractive/eigen-server/commit/61ab4aae0118b5384ba6c75c68d9bbfc5d54bd71) Thanks [@seenu-k](https://github.com/seenu-k)! - The `firebase` CLI is now suggested as `curl -sL https://firebase.tools | bash` rather than `npm install -g firebase-tools`, both in the missing-tooling report and in the scaffolded project's README. That installer is Google's own, it picks a standalone binary or npm to suit the machine, and it is the one the Firebase documentation leads with. The npm install still works; it just needs a global prefix the reader may not have write access to.

- [#46](https://github.com/eigeninteractive/eigen-server/pull/46) [`4efa591`](https://github.com/eigeninteractive/eigen-server/commit/4efa591cb75546194a4a6bc8ed984bf78c9cf782) Thanks [@seenu-k](https://github.com/seenu-k)! - Em dashes are gone from every line this repository writes. Most of that is comments and documentation, but some of it is text that ships:
  
  - **Error and response messages.** `State updated, try again` (kernel `stateUpdated`), `Too many requests in a short window. Slow down and try again.`, `Unsupported image type '…'. Use image/jpeg, …`, `Account deletion failed. Please try again`. Dispatch on `code`, never on `error`, so nothing that follows that rule is affected.
  - **OpenAPI descriptions**, and therefore the generated `eigen_api` Dart client and the published HTTP reference. Wording only; no operation, schema or status code moved.
  - **Engine-rendered public pages.** A page title now reads `Terms of Service: My Game`, joined with a colon rather than a dash, and the `/j` share description separates the versus line with a comma.
  - **`create-eigen-game`'s own output**, including the greeting, the missing-tooling report and the scaffolded project's README.
  
  `worker-configuration.d.ts` is untouched: it is Cloudflare's generated runtime types, reproduced by `wrangler types`.

## 0.9.0

### Minor Changes

- [#41](https://github.com/eigeninteractive/eigen-server/pull/41) [`3f65f4c`](https://github.com/eigeninteractive/eigen-server/commit/3f65f4cfbf5f3092381f6864e79cbb09e8eba268) Thanks [@seenu-k](https://github.com/seenu-k)! - Ask, rather than assume: every decision a scaffold makes is now a question, and every question has exactly one flag that answers it.
  
  The run opens by saying what it is about to build and **why Firebase is part of it**: that the Worker verifies Firebase ID tokens to decide who holds a seat, that turn notifications go through the same project, that it is free and one project serves every game. A second service arriving unannounced in a scaffold looks like an imposition; the reason costs four lines and it is not.
  
  It then checks the two CLIs and the Google sign-in and reports **every** problem at once, in the order they have to be fixed in, rather than the first one. A machine with neither CLI used to learn about `flutterfire` only after installing `firebase-tools` and running the whole thing again. If anything is missing, the question is whether to scaffold anyway and connect Firebase later, and the default is **no**: the tools are two commands away, and the alternative is an app that throws `Firebase is not configured` the moment it launches. Answering no writes nothing and prints the commands, including the `PATH` line that `dart pub global activate` needs and does not set.
  
  Git and the GitHub Actions workflows are questions too, defaulted yes and no respectively, each with its reason next to it. The package manager is asked only when nothing else can say, which replaces a silent fallback to pnpm that was written into every script in the generated project.
  
  **Breaking, and deliberately so: a run with no terminal now fails on an unanswered question instead of choosing for you.** The default that made this necessary is `--org`: a non-interactive run without it used to ship `com.example.my_game`, and Google Play makes that permanent at the first upload. A default is fine as the pre-filled answer to a question someone is looking at; it is not fine as a decision made in a pipe. The error prints the complete command to re-run with every default already filled in, so the fix is one paste and the value worth changing is visible in it.
  
  `--ci` is gone. It read as "I am running in CI", which is what it means in `npm ci`, in Jest, and in this CLI's own `isCI` check, while actually meaning "emit GitHub Actions workflows". It is now `--workflows` / `--no-workflows`, and the subcommand is `add workflows`. `add ci` still works, undocumented, because it is written into the README of every project already scaffolded.
  
  An occupied destination is refused **before** the first question rather than by `scaffoldGame` after the last one. Being told the directory was taken after carefully giving an organization is the same insult as being told about `flutterfire` after two minutes of Flutter and pub. The message names the first three things standing in the way, which usually settles whether the path was mistyped or already scaffolded once, where "not empty" only invites an `ls`. There is deliberately no offer to delete it: every other question here is reversible and that one is not. A directory that exists and is *empty* is no longer refused at all, since people make one out of habit. A cloned repository is not that case: `.git` stands in the way like any other entry, and the message names it, so `git clone` then scaffold still means scaffolding beside it and moving the result in.
  
  Also adds `--version`, and stops asking about git at all when the destination is already inside a repository, since the scaffold declines to nest one there whatever it is told.

## 0.8.1

### Patch Changes

- [#38](https://github.com/eigeninteractive/eigen-server/pull/38) [`2ebb404`](https://github.com/eigeninteractive/eigen-server/commit/2ebb40408e785b3f904e34e50f0500cd3f9008d5) Thanks [@seenu-k](https://github.com/seenu-k)! - Generate the Worker's types against the wrangler a scaffold actually installed.
  
  Every scaffolded project opened its first `wrangler dev` with `❓ Your types might be out of date`. Nothing was: the `Env` interface was complete and correct, bindings and all. `worker-configuration.d.ts` is committed, and its second line stamps the workerd version that produced the runtime types. `wrangler` floats on a caret, Cloudflare ships workerd about weekly, and the copy in `templates/worker` was generated whenever this package was last built. Across three weeks of workerd releases the whole diff is that one comment line, byte-identical either side of it, and `wrangler dev` compares the line.
  
  So the scaffold now runs `cf-typegen` in `server/` immediately after installing its packages, against the wrangler that install just resolved rather than the one this package was built with, and the file lands correct in the scaffold commit.
  
  Left alone deliberately: `dev.generate_types`, which would have Wrangler rewrite the file mid-`dev` instead of mentioning it. It trades one warning per workerd release for one silent write to a tracked file per workerd release, on the command an implementor runs all day, and on a team, for that line flipping back and forth as each machine's wrangler resolves differently. A warning costs nothing to ignore; a dirty tree does not. `cf-typegen` is there for the implementor who wants it gone, and `typecheck` has always regenerated before `tsc`.

## 0.8.0

### Minor Changes

- [#36](https://github.com/eigeninteractive/eigen-server/pull/36) [`8cc9d6b`](https://github.com/eigeninteractive/eigen-server/commit/8cc9d6b3fdc996890c02af9baab8280de9ea10bc) Thanks [@seenu-k](https://github.com/seenu-k)! - Configure Firebase as part of scaffolding, and show the applicationId while asking for it.
  
  A scaffold now finishes with a runnable app. `firebase_options.dart` was a throwing placeholder until `firebase:configure` had been run, so the first `flutter run` ended at `Firebase is not configured`, a step that lived only in the README, which is read after the failure rather than before it. It runs before the scaffold commit, so `firebase.json`, `google-services.json`, the generated `firebase_options.dart` and `web/firebase-config.js`, and FlutterFire's two Gradle edits are committed with everything else instead of arriving as the project's first diff.
  
  Never at the cost of the scaffold. The two CLIs and the Google sign-in are checked *before* the two minutes of Flutter and pub, and anything missing, including no terminal to answer the project prompt on, turns the step off, names what is missing and the command that installs it, and leaves exactly the scaffold that `--no-firebase` produces. Failures during the step itself are treated the same way: the project is complete, the commit still happens, and the summary ends by naming `firebase:configure`.
  
  `--no-firebase` skips it. `--firebase-project <id>` names the project instead of being asked, which is also the form that works with no terminal attached.
  
  The organization prompt shows the `applicationId` each answer produces, rather than describing how one is derived, and says when that string is also what gets registered in Firebase. `--org com.acme.chess` for a game called `chess` reads like the whole identifier and is not: it yields `com.acme.chess.chess`, Google Play makes that permanent at the first upload, and FlutterFire matches an existing Android app on exactly that string.
  
  The CLI now speaks in one voice, through [`@clack/prompts`](https://github.com/bombshell-dev/clack). Each phase of a scaffold is a named step whose subprocess output is shown while it runs, cleared when it succeeds, and kept when it fails, so progress is visible, a failure is still debuggable from what is on screen, and a successful run no longer ends in several hundred lines of pub, Flutter and package-manager chatter nobody read. The organization question renders the game name dimmed after the cursor while it is typed, which is the part that made `com.acme.chess` become `com.acme.chess.chess`, and a pasted answer that repeats the game name is offered the shorter one. Ctrl-C at the prompt exits without writing anything.
  
  Two registers, chosen by clack's own `isTTY`/`isCI`: a pipe or a CI log gets every tool's output in full, since that is what a log is read for. A pty that reports itself as a terminal with no width (`script`, some container terminals) is given the 80 columns clack assumes for a stream with no width at all, because `0` satisfies its check and the box rules it draws from that width were killing a scaffold partway through with `RangeError: Invalid string length`.

## 0.7.3

### Patch Changes

- [#34](https://github.com/eigeninteractive/eigen-server/pull/34) [`905b841`](https://github.com/eigeninteractive/eigen-server/commit/905b841158238c21bd7086d9a73e23a7a0fb4ba3) Thanks [@seenu-k](https://github.com/seenu-k)! - Say in the generated README that `firebase:configure` asks which Firebase
  project to use, and how to name it up front with
  `run firebase:configure -- --project my-project-id`.

## 0.7.2

### Patch Changes

- [#32](https://github.com/eigeninteractive/eigen-server/pull/32) [`258c2d7`](https://github.com/eigeninteractive/eigen-server/commit/258c2d7c53f31dfcfa8fa22832f378c0eaf3c4be) Thanks [@seenu-k](https://github.com/seenu-k)! - Refresh the seed launcher icons and splash art to the current brand accent.
  
  The four files under `templates/app-overlay/assets/icon/` were byte-identical to
  the brand assets as they stood before the accent moved to the Material 3 primary
  generated from `Colors.teal`, so scaffolded games were getting a mark drawn in
  `#2F6B5E` while the app theme, the worker's pages and the docs had all moved to
  `#006A60` / `#82D5C8`. Ink and paper are unchanged; only the green moved.
  
  The generated `main.dart` also stopped overriding `Branding.seedColor` with
  `Colors.indigo`, which left a scaffolded app indigo while its own icon, splash
  and website were teal. It now takes the default, with a comment saying how to
  make it yours.
  
  Also adds a commented-out `site` block to the generated `src/index.ts`. Nothing
  in the generated code previously pointed at the configuration that turns on the
  legal documents, which the app stores require.

## 0.7.1

### Patch Changes

- [#29](https://github.com/eigeninteractive/eigen-server/pull/29) [`1ad506f`](https://github.com/eigeninteractive/eigen-server/commit/1ad506f197759a742ffa8552a4b9e5dbc941adb3) Thanks [@seenu-k](https://github.com/seenu-k)! - Emit `^0.2.2`, so a new project gets the engine release that carries the brand
  palette, the served faces and the local-D1 migration step.
  
  No behaviour changes here. The range a scaffolded project receives comes from
  this package's own `@eigeninteractive/server` devDependency, which pnpm rewrites
  to an exact version when it packs, deliberately, because that is the version CI
  compiled the templates against. The consequence is that the range only moves
  when this package is republished: 0.7.0 was packed against 0.2.1 and goes on
  emitting `^0.2.1` however many engine releases follow it, and pnpm will keep
  resolving that to 0.2.1 because it satisfies the range.
  
  So an engine release needs a scaffolder release behind it, or new projects
  quietly start on the previous engine.

## 0.7.0

### Minor Changes

- [#25](https://github.com/eigeninteractive/eigen-server/pull/25) [`1e8923e`](https://github.com/eigeninteractive/eigen-server/commit/1e8923e89b19cd2f0c9c4688b9a97f634508a12b) Thanks [@seenu-k](https://github.com/seenu-k)! - Give a generated project the lint, format and editor configuration the engine
  uses on itself.
  
  A scaffold shipped ninety files and no opinion about how they should be
  formatted, so every editor did something different to them and an implementor's
  first `format` would have rewritten code they never wrote. Projects now get
  `biome.json` with this repository's rules, `.editorconfig`, and a `.vscode/`
  that recommends the Biome extension and sets it as the formatter for the
  languages it owns. `lint` and `format` scripts run from the repository root,
  where Biome is installed. No language is exempted from formatting: nothing
  generated depends on a comment surviving in a file a formatter may rewrite.
  
  The Flutter half is excluded: `dart format` owns it.
  
  A test scaffolds a project and runs Biome inside it, so the generated files are
  held to the configuration they ship with. Its first run found two violations:
  in the `biome.json` this change adds.
  
  `pnpm-lock.yaml` at the root is no longer ignored. It described nothing when the
  root had no dependencies; now that it pins Biome, it is a lockfile like any
  other and is committed. Only the installed tree is ignored.

- [#24](https://github.com/eigeninteractive/eigen-server/pull/24) [`e3f94cd`](https://github.com/eigeninteractive/eigen-server/commit/e3f94cd70125b472cdee5ac5ba83fd6eaede3f5b) Thanks [@seenu-k](https://github.com/seenu-k)! - Apply the engine's D1 migrations to the local database before `wrangler dev`,
  and describe what pnpm's release quarantine actually does.
  
  A generated project's `dev` script started a Worker against an empty local D1,
  so the scheduled handler failed on its first run with
  `D1_ERROR: no such table: users` and again with `no such table: games`: two
  screens of stack trace before the first request, on a project that had done
  nothing wrong. `dev` now runs the new `db:migrate:local` script first, which is
  idempotent: it applies `0000_init.sql` once and does nothing thereafter.
  
  `pnpm-workspace.yaml` is now comments-free, and what it used to say has moved
  into `server/README.md`. The comment offered a commented-out
  `minimumReleaseAgeExclude` block to uncomment, which was wrong twice over: pnpm
  writes that key itself, directly above the comment explaining why it was
  commented out, and pins one exact version per entry so the exemption expires
  with the version instead of opening the whole scope. Prose in that file could
  not survive anyway, since pnpm rewrites it in place and a YAML formatter is free to
  move whatever is left. The README says what both keys are for, including the
  one place the release quarantine is silent: `pnpm create eigen-game`, where
  there is no manifest to record an exemption in.

## 0.6.0

### Minor Changes

- [#21](https://github.com/eigeninteractive/eigen-server/pull/21) [`a804fb0`](https://github.com/eigeninteractive/eigen-server/commit/a804fb0f4cbb2e614a5d30de2f590bc9b75362bc) Thanks [@seenu-k](https://github.com/seenu-k)! - End a scaffold with a summary rather than a single line, ignore what a root
  script leaves behind, and record in the generated `pnpm-workspace.yaml` what
  pnpm 11's `minimumReleaseAge` does to an engine release.
  
  A run prints several screens belonging to other tools (pnpm's `dlx` install,
  `flutter create`, pub, two icon generators, the server install) so `Created
  my-game in …` was indistinguishable from the noise above it. The summary names
  where the project went, whether the scaffold was committed, and the two files a
  game is written in: `server/src/module/v1.ts` and `app/lib/game/v1/rules.dart`.
  `ScaffoldResult` carries a `git` outcome so it reports rather than guesses.
  
  The root `package.json` declares no dependencies, only forwarding scripts into
  `server/` and `app/`, so the first `pnpm contract` left an untracked
  `node_modules/` and an empty lockfile beside the scaffold's own commit. Both are
  ignored now, anchored so `server/pnpm-lock.yaml` and `app/pubspec.lock` stay
  committed. npm strips `.gitignore` from tarballs, so each of these files has a
  packaged twin under `templates/scaffold/`; a test now holds the two identical,
  because they had already drifted.
  
  The generated README now gives the two Firebase CLI installs, the `PATH` line
  `dart pub global activate` does not write, and when they start to matter: rules,
  fixtures and `wrangler dev` need neither, but the app throws `Firebase is not
  configured` on launch until `firebase:configure` has run once.
  
  The `minimumReleaseAgeExclude` block is commented out, because nothing needs it:
  `minimumReleaseAgeStrict` is false unless `minimumReleaseAge` is set explicitly,
  so a range only a fresh release satisfies still installs it. It matters for
  anyone whose organization sets that setting, since strict resolution then fails an
  install on the day an engine release ships instead of falling back, and the
  comment says so, next to the cost of excluding packages that execute during a
  build.

## 0.5.0

### Minor Changes

- [#19](https://github.com/eigeninteractive/eigen-server/pull/19) [`993883f`](https://github.com/eigeninteractive/eigen-server/commit/993883f8bb71ebfb36708e2badd7ae98859b7094) Thanks [@seenu-k](https://github.com/seenu-k)! - Initialise a git repository and commit the scaffold, and ask for the Android
  organization when it is not given.
  
  The scaffold runs `flutter_launcher_icons` and `flutter_native_splash`, which
  write generated-but-committed files across `android/`, `web/` and `assets/`.
  Without a first commit there is no baseline, so the first branding change is
  indistinguishable from the files the scaffolder happened to produce. `--no-git`
  opts out, and a scaffold created inside an existing checkout is left alone
  rather than given a nested repository.
  
  `--org` is now asked for interactively when omitted and there is a terminal,
  because it becomes the Android `applicationId`, which Google Play makes
  permanent at first upload. Both the flag and the answer are validated as
  reverse domain notation, so `com.example-games` fails at scaffold time rather
  than at the first Gradle build. An empty value still falls back to
  `com.example`, and non-interactive use is unchanged.

### Patch Changes

- [#19](https://github.com/eigeninteractive/eigen-server/pull/19) [`993883f`](https://github.com/eigeninteractive/eigen-server/commit/993883f8bb71ebfb36708e2badd7ae98859b7094) Thanks [@seenu-k](https://github.com/seenu-k)! - Use **EigenInteractive** as the product name throughout, matching the domain,
  the npm scope and the GitHub organization. Package descriptions, READMEs and
  the OpenAPI document title change; every identifier (`@eigeninteractive/*`,
  `eigen_flutter`, `create-eigen-game`, the `Eigen-Signature` header) is
  untouched.

## 0.4.0

### Minor Changes

- [#15](https://github.com/eigeninteractive/eigen-server/pull/15) [`4ef00fe`](https://github.com/eigeninteractive/eigen-server/commit/4ef00fea6e0e145ce22df646b6ceb575780315e5) Thanks [@seenu-k](https://github.com/seenu-k)! - Scaffolded games get a native release path and real branding: signing, R8 and
  obfuscation config, Fastlane, and launcher and splash icons generated and
  applied at scaffold time.
  
  GitHub Actions workflows are **opt-in**. `release.yml` needs an upload keystore
  and a Play service account that a new project does not have, so generating it
  by default put a failing build on `main` from the first push. Pass `--ci` at
  scaffold time, or run `create-eigen-game add ci` inside an existing project
  once you are ready to ship.
  
  Fixes template rendering corrupting binary files. `renderTree` read every file
  as UTF-8 and wrote it back, so any byte that is not valid UTF-8 became U+FFFD,
  and it walked the destination rather than the template, which for the app
  overlay meant rewriting everything `flutter create` had just produced. Every
  scaffolded project has been getting a damaged Gradle wrapper JAR and damaged
  launcher icons. Nothing caught it because the end-to-end check runs `flutter
  analyze`/`test`/`build web`, none of which read those bytes.
  
  Two edits to Flutter's own output are gone. The release signing config no
  longer prepends `import java.util.Properties`; parsing `key.properties` with
  the Kotlin stdlib needs no import, so the edit is append-only and cannot
  collide with what `flutterfire configure` writes. The notification icon and its
  Firebase meta-data now come from `eigen_flutter`'s Android plugin via manifest
  and resource merging, so the scaffold no longer writes a drawable or touches
  the app manifest at all.
  
  The pinned `eigen_flutter` range moves to `^0.3.0`, which is where the
  notification icon and its Firebase meta-data now live.

## 0.3.0

### Minor Changes

- [#11](https://github.com/eigeninteractive/eigen-server/pull/11) [`dc72d95`](https://github.com/eigeninteractive/eigen-server/commit/dc72d95bde0f48f16d8412c1223f9466ebfadc0a) Thanks [@seenu-k](https://github.com/seenu-k)! - Pair scaffolded projects with the current Flutter client, and release
  independently of the engine
  
  Generated apps now install `eigen_flutter@^0.2.0` rather than `^0.1.0`, so the
  two halves of a new project speak the same engine. `pnpm install` in the
  generated server also no longer fails on pnpm's ignored-build-scripts check.
  
  `create-eigen-game` has left the `fixed` changesets group and versions on its
  own from here, so a scaffolder fix no longer moves the engine packages onto a
  new version line. The engine range it emits now comes from the engine version
  its templates were compiled against rather than from its own version number,
  which is what made that group membership load-bearing.

## 0.2.0

### Minor Changes

- [#5](https://github.com/eigeninteractive/eigen-server/pull/5) [`ddd4893`](https://github.com/eigeninteractive/eigen-server/commit/ddd4893a7e45c743345adbd56dbc6870f6dbb042) Thanks [@seenu-k](https://github.com/seenu-k)! - Clean up public API surface
