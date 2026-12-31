---
"@eigeninteractive/rules": minor
"@eigeninteractive/kernel": minor
"@eigeninteractive/server": minor
"@eigeninteractive/testkit": minor
"create-eigen-game": minor
---

Return `next` or `outcome` from each state transition. Use `turn`, `collect`, `open` and `continueWith` for required moves, simultaneous answers and optional claims. Collections preserve their deadline across submissions and can run independent player banks. Read `data.type` in `applyLifecycle` and `data.expired` on timeout. Game summaries expose only the caller's outstanding response. Regenerate the client and update local rules together.

Keep playerLimits, timingOptions, ratingPool and botSeatable as functions on both platforms. Regenerate Dart payloads to use the typed board context for each rules version. Use the shared timingOptions fixture to compare clock modes and bounds.

Page frame history using latestVersion and finalize replays only after finish delivery. Repair delayed rosters independently, retry interrupted finishes and recheck inactivity before cleanup. Apply the D1 migration before deploying.

Use a discriminated union for tagged actions. Import only Worker configuration and adapters from the server entry point. Low-level D1 writers, object messages and the unused analysis commerce vocabulary have been removed from the public API. Generated projects pin the CLI that supplies development and deployment commands.
