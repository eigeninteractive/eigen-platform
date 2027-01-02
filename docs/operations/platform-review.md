# Platform review

Make several independently deployed games easy to build, maintain and operate.
The platform remains pre-1.0. Development databases and contracts are disposable.
Use the simplest correct baseline today. Exercise future upgrade paths on test
data before promising compatibility to players.

This review records local evidence and design decisions. Open boxes need a
configured pilot or final verification. CI results belong to the PR.

## 1. Rules and game development

- [x] Review the developer-facing rules API against a complete hidden-information game.
- [x] Assess TypeScript and Dart duplication, generated contracts and package boundaries.
- [x] Exercise simultaneous actions, claims, hidden views, multiplayer teams, clocks and lifecycle.
- [x] Validate a second game through the authoring, client and server workflow.
- [x] Review deterministic simulation, bot development and test ergonomics.

The hidden deployment game and **Fourfold**, a temporary four-seat card game,
both fit the rules API. Fourfold used opposite-seat partners, private hands,
simultaneous secret bids, follow-suit play and a team result. A collection
kept the other bidders' observations unchanged. Four isolated browser profiles
received disjoint hands, submitted bids together, finished three tricks and
agreed on the two winners. The testkit's board, card and reaction cases cover
other turn shapes, including intercepts and explicit response windows.

Keep the TypeScript authority, native Dart offline play and one set of
generated payload types. Shared fixtures catch divergent behaviour. Ten
seeded deals matched in both runners, including opening state, 16 moves,
private projections and replay. A bot can now record the human seat too.
Replay checks concrete moves. It cannot tell you if two bots would choose the
same move. Exercise the native bot directly as well. No additional runtime,
shared rules language or permanent sample app is required.

## 2. Flutter and presentation

- [x] Review the Flutter and shell public APIs, navigation, branding and onboarding.
- [x] Review rapid consecutive moves, transitions, replay and recovery.
- [x] Verify accessibility, responsiveness and adaptive layouts.
- [x] Decide which preferences, audio and haptics belong in shared infrastructure.
- [x] Keep game-specific behaviour and presentation in game code.

Keep shared navigation, sign-in, default theme, settings, match controls and
replay in the shell. Use the typed content context for custom play surfaces.
Use the game preferences schema for account choices and keep device theme
and notification permission separate. Existing shell feedback covers invalid
actions and match results. Leave game audio and custom haptics to each game
until two games need the same controls.

The solo picker now labels the additional seats by their number. One can be
a partner. Tested browser semantics from 320 × 568 to tablet width, light and
dark themes, a mid-trick reload and replay entry. The pilot still needs screen
reader, large text and touch checks on hardware.

### Branding and onboarding validation

- [x] Generate Android and web branding from one public file and verify drift locally.
- [x] Exercise the optional introduction, interactive completion, explicit sign-in,
      return visits and Skip in an isolated Strategy web build on local workerd.
- [x] Check the public pages and Android association response against a test host.
- [x] Check the default policy with game disclosures and a complete replacement.
      Keep disclosures explicit because the Worker cannot infer client SDK choices.
- [x] Capture the real Strategy board twice from a fixed observation. Both
      1080 × 1920 PNGs matched byte for byte. No bot or live account was needed.
- [ ] Verify launcher masks, splash, native App Links and production signing
      with a release device. Review the game-specific operator details, legal
      copy, support address, social previews and final store artwork before launch.

## 3. Developer experience

- [x] Simplify generated projects and configuration.
- [x] Separate application checks from Play distribution.
- [x] Check upgrades of existing projects without overwriting game-owned files.
- [x] Review local startup, hot reload, diagnostics and errors.
- [x] Check documentation against working examples and the CLI and generator boundaries.

A clean scaffold ran with local packages, the normal Worker launcher, generated
payloads, shared fixtures and the release web build. Doctor checked contract
drift. The module watcher regenerates the contract and leaves reload to Flutter.
Keep the scaffolder responsible for setup and the generator responsible for
payloads and fixtures. Existing games own their project files. Review template
changes before adopting them. `add workflows` writes checks only and
`add play-release` installs a separate main-push upload after signing setup.
Both refuse to overwrite their target. See [store release](../../web/docs/ship-it/store-release.md).

## 4. Authentication and integrations

- [x] Verify guest upgrades, account linking, restoration and sign-out.
- [x] Separate Analytics, Crashlytics and push configuration.
- [x] Review consent, event coverage, notification preferences and optional service failures.
- [ ] Pilot Google OAuth, Resend, SES and installed Android sessions.

Guest entry stays explicit. The session and shell suites cover credential
retirement, confirmation before switching accounts, OTP retries, browser
cookies and native token handling. Fourfold reused browser sessions. Local
guest creation hit HTTP 429 during repeated fresh runs. Reuse player profiles
and wait for the cooldown when testing at one address.

Firebase stays in one optional adapter. Each service starts disabled in the
template. Optional adapter failures leave gameplay available. The generated
initializer analyzed against local packages with dummy options. Analytics
includes identity, guest upgrade, match and social events, so resolve consent
before enabling it. Sign-out clears the user ID and account type.
Keep private moves, hands and credentials out of events.
See [push configuration](../../web/docs/ship-it/push.md).

**Pilot owner, game operator.** Test Google cancel, redirect and linking from
an installed Android build and mobile browser. Deliver a code with each
sender. Restart, sign out, change accounts and verify session revocation.
Check SDK collection before consent, after opt-in and after withdrawal and
restart. Verify push permission denial, registration after a user gesture,
foreground suppression, background navigation and sign-out cleanup.

## 5. Future compatibility

- [x] Exercise older clients against newer Workers and the opposite direction.
- [x] Continue and replay retained matches, including delayed offline uploads.
- [x] Review fresh and upgraded server and device storage.
- [x] Rehearse staged rollout and rollback using disposable data.

`upgrade.spec.ts` exercises both rules version mismatches, retained play and
delayed uploads. A separate local run alternated v1, v2 and v1 HTTP handlers
over a retained v1 match. This models a compatible rollback. Once v2 games
exist, a recovery build must still understand them. Keep creation on the
current rules only.

Compared all 25 D1 and five object tables against the previous complete chains
on disposable SQLite databases before the commerce changes. The new baseline
also enforces ownership of transactions, provider bindings, checkouts and
grants at write time. Deletion removes the bindings, checkouts and grants,
and clears the owner and private refresh state on retained transactions.
Reopened a populated device replica with an unsynced move. The three schemas
now start fresh. Use separate development storage for this cut, including a
new browser profile. There is no upgrade from discarded baselines. The next
schema change that must retain data needs a populated upgrade test.

On macOS, WebKit reused an earlier origin's filesystem database across
temporary browser profiles. The scaffold smoke test now reserves a fresh
loopback port per build. This isolates browser storage without clearing
developer profiles or changing the replica name.

## 6. Operations

- [x] Review diagnostics, observability and actionable error messages.
- [x] Measure resource use, long sessions, replay growth and deployment costs.
- [x] Review rate limits, abuse prevention, security and dependency maintenance.
- [x] Restore local backups and review deployment procedures.
- [ ] Rehearse hosted recovery, rollout and rollback with isolated infrastructure.
- [x] Exercise connectivity loss and offline recovery.

A temporary 1,002-move counter match replayed 1,003 positions in pages of
1,000 and three. The response bodies totaled 146,323 bytes, stored state
52,049 bytes and local object storage 184,320 bytes. Each completed four-seat
deal had 17 transitions in a 53,248-byte SQLite file. These sizes depend on
the game. At a million such deals, 53 GB would cost roughly $10 per month
for [object storage alone](https://developers.cloudflare.com/durable-objects/platform/pricing/)
at the reviewed paid rate after 5 GB included. Local files do not measure
billed storage, CPU, requests, indexed writes, D1 or active connection duration.
Measure these on the pilot before setting retention or adding compression.

Local SQLite copies of the registry and four game objects passed integrity
checks after restore. A solo deal completed offline, then uploaded on
reconnect. Review auth, Worker and game diagnostics separately. A healthy
public endpoint cannot establish that signing in or saving a move works.

**Pilot owner, deployment operator.** Exercise the [deployment checklist](../../web/docs/ship-it/deploy-the-worker.md)
on isolated resources. Enable the intended rate limits. Record an authenticated
baseline and recovery point. Restore [D1](https://developers.cloudflare.com/d1/reference/time-travel/)
and game storage separately. Check authoritative transitions against the
registry, ratings and grants before resuming writes. Rehearse key recovery
and compatible code rollback. Track request errors, alarm lag, reconciliation
failures and usage through a long connected game.

## 7. Commerce

- [x] Review purchasing experience, restoration and offline permissions.
- [x] Address missed refund notifications and reconciliation.
- [ ] Pilot Google Play, Stripe and Razorpay sandboxes with configured products.

Keep the server responsible for granting access. Store tests cover available
products, trials and purchase recovery. Local play cannot mint a grant or
bypass server checks on upload. The D1 inbox retries incomplete work. Separate
checks cover Play acknowledgements, subscription boundaries and missed
changes through each provider's APIs. Settled purchases have no periodic
read. The operations endpoint reports due counts and the oldest deadline per
store so a growing backlog is visible even when no request fails.
[Recovery and operator checks](../../web/docs/build-a-game/monetization.md#recover-missed-purchases-and-changes)
describe the schedule and retention limits.

For the [storefront pilot](https://github.com/eigeninteractive/eigen-platform/issues/87),
close checkout before the return, interrupt delivery, verify a delayed Play
acknowledgement and restore on another device. Test Play refund with and
without revocation, partial voids, missing quantities, duplicate events,
suspension and recovery, Razorpay dispute resolution, subscription invoice
refunds, ownership conflicts and offline expiry. Check the deployed cron,
feed permissions, backlog and alerting with an operator.

## 8. Releases

- [x] Review the three pending dependency updates and documentation advisories.
- [x] Assess CI duration, release ordering and registry visibility.
- [x] Define the criteria for a future public API and deprecation policy.
- [x] Recheck every item against the final diff, tests and remaining pilot work.

[The last main gate](https://github.com/eigeninteractive/eigen-platform/actions/runs/53176655755)
took 5m48s. Android scaffold and Flutter checks took about 5m each in
parallel. Keep the long simulation and multi-browser checks outside routine
CI. Retain [dependency-ordered publication](releases.md). A local workspace
can satisfy unpublished dependencies. A fresh external project cannot.

Recheck [workers-types](https://github.com/eigeninteractive/eigen-platform/pull/219)
and [the server group](https://github.com/eigeninteractive/eigen-platform/pull/220)
on current main. The new OpenSkill options are opt-in. Review
[Hono 5](https://github.com/eigeninteractive/eigen-platform/pull/221) separately
for ESM, adapter and middleware changes. The server uses ESM and the current
OpenAPI peer range permits 5. These PRs were behind main. Keep their lockfile
diffs separate. [Toolchain advisories](../blockers.md) remain open, including
three critical entries in the documentation dependency tree.

Before declaring 1.x, prove a second independent game can ship and upgrade
with the documented extension points. Complete the provider and recovery
checks above. Specify supported package entry points, generated contracts
and wire behaviour. After 1.0, document replacements and deprecate APIs in
a compatible minor before removal in a major. Rules and storage retention
follow actual installed clients and saved games. No freeze is implied here.
