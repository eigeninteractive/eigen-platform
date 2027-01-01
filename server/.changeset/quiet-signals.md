---
"@eigeninteractive/kernel": minor
"@eigeninteractive/testkit": minor
"@eigeninteractive/server": minor
"@eigeninteractive/rules": minor
"create-eigen-game": patch
---

Declare optional account preferences on the game module and sync per-field edits across devices. Apply the new D1 migration before deploying the Worker.

Record private views and seeded bot replies with `transcriptFixtureCase`. Use `writeTwinFixture` in place of `writeRngFixture` for all fixture kinds. The starter board now demonstrates results and replay.
