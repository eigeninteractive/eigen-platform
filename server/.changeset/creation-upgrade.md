---
"@eigeninteractive/server": patch
"@eigeninteractive/kernel": patch
"@eigeninteractive/testkit": patch
---

Recover a committed multiplayer or solo game when its creator retries the same request after a rules upgrade. New games still require the latest rules. Validate a single seat limit against the other default.

Accept strongly typed rules directly in kernel scenarios and reject missing rules versions when exporting a game contract.
