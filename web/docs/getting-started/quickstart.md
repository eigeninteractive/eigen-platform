---

sidebar_position: 2
title: Quickstart
description: Scaffold a turn-based multiplayer game, run both halves locally (the Cloudflare Worker and the Flutter app), and make your first rules change.
---

# Quickstart

One command scaffolds both halves of a game into your own repository: the
Cloudflare Worker that owns the rules, and the Flutter app that draws them.

## Before you start

Install [Node, Flutter and Chrome](./prerequisites.md). The initial dependency
install needs network access. Local games need no cloud accounts or credentials.

## Scaffold

```bash
pnpm create eigen-game my-game
# or: npm create eigen-game@latest my-game
```

Choose your Android organization carefully. Google Play fixes the
application ID at first upload. See [scaffolder flags](../how-it-works/the-scaffolder.md)
for scripted setup and optional integrations.

The commands below use pnpm. With npm, use `npm run` for project scripts.

## Play locally

```bash
cd my-game
pnpm run dev
```

The launcher prepares local D1, creates private settings in `server/.dev.vars`
and starts the Worker and Flutter app.

In Chrome, choose **Play as guest**, **New Solo Game**, then **Play**.
Add one to the counter. The [sample bot](../build-a-game/bots.md)
adds one on its turn. Reach the target first to win.

For a registered account, choose **Continue with email**. Enter a test address
and open [the local inbox](http://127.0.0.1:8788/) to read its six-digit code.
The inbox stays on your machine. Use a separate browser profile to test a
second player. Tabs in the same profile share a cookie. To keep a guest's
games, use **Settings → Save your progress** and verify a new address.
An existing account needs a separate switch confirmation.

Restarting restores a valid session. If sign-in is unavailable, check the
Worker terminal and retry the connection. The default launcher uses
`localhost:7357` for Chrome, `localhost:8787` for the Worker and
`127.0.0.1:8788` for the inbox. To change the Worker port, set
`BETTER_AUTH_URL` in `server/.dev.vars` to `http://localhost:<port>`.
Use the same URL in `app/app-config.json` if testing a release web build.

## The development loop

- Changes in `server/src/module` regenerate the contract, Dart payloads and
  fixtures. After generation, press `r` in Flutter to reload. Press `q` to quit.
- The launcher enables local email sign-in. Release builds default to guest
  play until you [configure registration](../ship-it/configure.md#the-app).
- Use `pnpm run dev:android` with a running Android emulator or `pnpm run dev:server`
  to run the Worker and inbox without Flutter or contract generation.
- Run `pnpm run doctor` for diagnostics and `pnpm run check` to validate both halves.
- Restarting keeps local accounts and games. Stop the processes before
  `pnpm run dev:reset`. It asks before removing local Wrangler state.
  It keeps `server/.dev.vars` and the browser or emulator storage. Clear that
  storage separately when you need a completely fresh test device.

See [the rules contract](../build-a-game/the-contract.md) for the game model
or [working with an agent](../build-a-game/with-an-agent.md) for the coding skill.

## Change the rules

Open `server/src/module/v1.ts` and
bound what a player may add per turn:

```ts
const actionSchema = z.object({ amount: z.int().min(1).max(3) });
```

That is a schema change, so regenerate the contract from the repository root:

```bash
pnpm run contract
```

The Worker and generated Dart JSON parser now reject `amount: 4`. The UI can
also construct an action directly, which bypasses JSON parsing. In
`app/lib/game/v1/rules.dart`, update the expression in `isValidAction` so
the board checks the same range before submitting a move:

```dart
pending.contains(playerIndex) && data.amount >= 1 && data.amount <= 3
```

Run the shared fixtures from the game repository root:

```bash
(cd server && pnpm run test)
(cd app && flutter test)
pnpm run contract:check
```

Commit the rules, `server/game-contract.json`, generated Dart payloads and
fixture copies together. When a hook changes behavior, update the corresponding
fixture in `server/src/module/fixtures/v1/` and regenerate the contract.

Before anything has shipped, edit the seeded v1 unit freely.

---

[Your first game](./your-first-game.md) walks through Rock–Paper–Scissors
in both languages. Prefer to wire the two halves up yourself, or add
EigenInteractive to an app you already have? See
[Set up without the scaffolder](./manual-setup.md).
