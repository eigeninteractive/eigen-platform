---
"@eigeninteractive/rules": minor
"@eigeninteractive/kernel": minor
"@eigeninteractive/server": minor
"@eigeninteractive/testkit": minor
"create-eigen-game": minor
---

Return `next` or `outcome` from each state transition. Use `turn`, `collect`, `open` and `continueWith` for required moves, simultaneous answers and optional claims. Collections preserve their deadline across submissions and can run independent player banks. Read `data.type` in `applyLifecycle` and `data.expired` on timeout. Game summaries expose only the caller's outstanding response. Regenerate the client and update local rules together.

Keep playerLimits, timingOptions, ratingPool and botSeatable as functions on both platforms. Regenerate Dart payloads to use the typed board context for each rules version.
