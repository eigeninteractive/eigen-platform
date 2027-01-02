---
"@eigeninteractive/kernel": minor
"@eigeninteractive/rules": minor
"@eigeninteractive/server": minor
"@eigeninteractive/testkit": minor
"create-eigen-game": minor
---

Start each game with a single D1 and Durable Object schema. Use new development storage when adopting this release. Fixture authors can record every seat with a bot. Set visiblePending on action fixtures when the acting player sees only some of the required seats.

Use the scaffold's hourly commerce cron alongside daily maintenance. Failed daily maintenance passes report a failed scheduled invocation after independent work finishes. Operator responses disable caching. Authenticated webhooks and hosted checkouts now persist follow-up work in D1. Stripe, Razorpay and Play recover missed changes through provider APIs. Custom adapters should split webhook authentication from resolution, replace batch reconciliation with individual refreshes and provide recovery feeds where available. Play refunds without revocation keep access.

The local launcher uses the loopback port from `BETTER_AUTH_URL`. Generate pull request checks separately from automatic Play uploads. Run `add workflows` followed by `add play-release` when ready to ship. Configure push, Analytics and Crashlytics independently, all disabled by default.

Scaffolded projects require branding.json for Flutter, Android and the Worker. Doctor and deploy check it before continuing. Use eigen assets generate, check and screenshots to maintain artwork and capture fixed positions. Enable the site for /support alongside the legal pages. Add plain-text privacy disclosures with site.legal.dataPractices. Add /support to Wrangler's Worker-first routes and the Workbox navigation denylist in existing games. Check local Android links with eigen dev doctor --links.

Use Hono 5 with Zod OpenAPI 1.8 and OpenSkill 5.2. Game and commerce request limits cover the collection and its subpaths once. Teammates must return the same placement. The kernel’s displayRating now accepts a Rating object and uses OpenSkill’s ordinal estimate with the same point scale. The standard Clack organization prompt shows the game suffix in the question. The testkit loads TypeScript contracts with tsx 4.23.18.

Configure the Worker once with createEngine and export its worker and GameDO. Use createTestEngine from server/testing in local test workers. Import custom payment provider contracts from server/commerce-kit and schema inspection from rules/schema. Timing defaults to untimed, rating to unrated and bot compatibility to unrestricted. Set expected.clientValid in shared fixtures when only full state reveals an illegal move.
