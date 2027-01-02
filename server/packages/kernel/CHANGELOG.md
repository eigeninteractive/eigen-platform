# @eigeninteractive/kernel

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
  - @eigeninteractive/rules@0.18.0

## 0.17.0

### Minor Changes

- [#213](https://github.com/eigeninteractive/eigen-platform/pull/213) [`dcd720a`](https://github.com/eigeninteractive/eigen-platform/commit/dcd720aa094b715af76a26ed46a2e91f6bf34b13) Thanks [@seenu-k](https://github.com/seenu-k)! - Declare optional account preferences on the game module and sync per-field edits across devices. Apply the new D1 migration before deploying the Worker.
  
  Record private views and seeded bot replies with `transcriptFixtureCase`. Use `writeTwinFixture` in place of `writeRngFixture` for all fixture kinds. The starter board now demonstrates results and replay.

### Patch Changes

- Updated dependencies [[`dcd720a`](https://github.com/eigeninteractive/eigen-platform/commit/dcd720aa094b715af76a26ed46a2e91f6bf34b13)]:
  - @eigeninteractive/rules@0.17.0

## 0.16.1

### Patch Changes

- [#211](https://github.com/eigeninteractive/eigen-platform/pull/211) [`c90e12f`](https://github.com/eigeninteractive/eigen-platform/commit/c90e12f113b60779221e46c0b940096044bf78b7) Thanks [@seenu-k](https://github.com/seenu-k)! - Recover a committed multiplayer or solo game when its creator retries the same request after a rules upgrade. New games still require the latest rules. Validate a single seat limit against the other default.
  
  Accept strongly typed rules directly in kernel scenarios and reject missing rules versions when exporting a game contract.
- Updated dependencies []:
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

## 0.15.1

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.15.1

## 0.15.0

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.15.0

## 0.14.2

### Patch Changes

- [#192](https://github.com/eigeninteractive/eigen-platform/pull/192) [`91fd041`](https://github.com/eigeninteractive/eigen-platform/commit/91fd041e09fd63de8c0ef5482e225d080e5959fd) Thanks [@seenu-k](https://github.com/seenu-k)! - Update OpenSkill and the HTTP validation dependencies. New games use TypeScript 7.1, Biome 2.6.12 and the Material 3 Expressive score style.
- Updated dependencies []:
  - @eigeninteractive/rules@0.14.2

## 0.14.1

### Patch Changes

- [#180](https://github.com/eigeninteractive/eigen-platform/pull/180) [`6d3472f`](https://github.com/eigeninteractive/eigen-platform/commit/6d3472f66672a7de977def33b943da5b945bc459) Thanks [@seenu-k](https://github.com/seenu-k)! - Update Hono and JOSE, align the Drizzle runtime and migration generator at RC6, and select the sfc32 random stream explicitly so server games replay identically on Dart.
- Updated dependencies []:
  - @eigeninteractive/rules@0.14.1

## 0.14.0

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.14.0

## 0.13.0

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.13.0

## 0.12.2

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.12.2

## 0.12.1

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.12.1

## 0.12.0

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.12.0

## 0.11.0

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.11.0

## 0.10.0

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.10.0

## 0.9.0

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.9.0

## 0.8.0

### Patch Changes

- Updated dependencies [[`3dc7a3b`](https://github.com/eigeninteractive/eigen-platform/commit/3dc7a3b4a2792669924eccdd46f2e969924b3874)]:
  - @eigeninteractive/rules@0.8.0

## 0.7.0

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.7.0

## 0.6.1

### Patch Changes

- Updated dependencies []:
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

## 0.5.2

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.5.2

## 0.5.1

### Patch Changes

- Updated dependencies [[`e8be483`](https://github.com/eigeninteractive/eigen-platform/commit/e8be48352e5e6408ebb4bd05d7d0c00a162ec12e)]:
  - @eigeninteractive/rules@0.5.1

## 0.5.0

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
- Updated dependencies [[`6075b87`](https://github.com/eigeninteractive/eigen-platform/commit/6075b87bc44a2ca536c989531590a169b112b081), [`d87de0e`](https://github.com/eigeninteractive/eigen-platform/commit/d87de0eb19b0bfed248ea43f24ceb9fc62332db0), [`25b9239`](https://github.com/eigeninteractive/eigen-platform/commit/25b923910be86edbfd66a0cd7dbf8e3955fc3f67)]:
  - @eigeninteractive/rules@0.5.0

## 0.4.1

### Patch Changes

- Charge budget clocks according to the persisted turn that ended, including
  budget-to-override, override timeout, and finishing transitions, and arm
  deadline alarms at the first genuinely expired millisecond.

- [#2](https://github.com/eigeninteractive/eigen-platform/pull/2) [`55f0ac8`](https://github.com/eigeninteractive/eigen-platform/commit/55f0ac878338a0141ba4e7f2ddb702f2a1a2ab75) Thanks [@seenu-k](https://github.com/seenu-k)! - Point package source, issue, changelog, and release metadata at the unified
  `eigen-platform` repository. Runtime behavior is unchanged.
- Updated dependencies [[`55f0ac8`](https://github.com/eigeninteractive/eigen-platform/commit/55f0ac878338a0141ba4e7f2ddb702f2a1a2ab75)]:
  - @eigeninteractive/rules@0.4.1

## 0.4.0

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.4.0

## 0.3.1

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.3.1

## 0.3.0

### Patch Changes

- Updated dependencies []:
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
  - @eigeninteractive/rules@0.2.5

## 0.2.4

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.2.4

## 0.2.3

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.2.3

## 0.2.2

### Patch Changes

- Updated dependencies []:
  - @eigeninteractive/rules@0.2.2

## 0.2.1

### Patch Changes

- [#19](https://github.com/eigeninteractive/eigen-server/pull/19) [`993883f`](https://github.com/eigeninteractive/eigen-server/commit/993883f8bb71ebfb36708e2badd7ae98859b7094) Thanks [@seenu-k](https://github.com/seenu-k)! - Use **EigenInteractive** as the product name throughout, matching the domain,
  the npm scope and the GitHub organization. Package descriptions, READMEs and
  the OpenAPI document title change; every identifier (`@eigeninteractive/*`,
  `eigen_flutter`, `create-eigen-game`, the `Eigen-Signature` header) is
  untouched.
- Updated dependencies [[`993883f`](https://github.com/eigeninteractive/eigen-server/commit/993883f8bb71ebfb36708e2badd7ae98859b7094)]:
  - @eigeninteractive/rules@0.2.1

## 0.2.0

### Minor Changes

- [#5](https://github.com/eigeninteractive/eigen-server/pull/5) [`ddd4893`](https://github.com/eigeninteractive/eigen-server/commit/ddd4893a7e45c743345adbd56dbc6870f6dbb042) Thanks [@seenu-k](https://github.com/seenu-k)! - Clean up public API surface

### Patch Changes

- Updated dependencies [[`ddd4893`](https://github.com/eigeninteractive/eigen-server/commit/ddd4893a7e45c743345adbd56dbc6870f6dbb042)]:
  - @eigeninteractive/rules@0.2.0

## 0.1.0

Initial release. The Eigen engine, a server-authoritative engine for turn-based
multiplayer games on Cloudflare Workers.

Documentation: <https://eigeninteractive.com>

Subsequent entries in this file are generated by
[changesets](https://github.com/changesets/changesets); do not edit them by hand.
