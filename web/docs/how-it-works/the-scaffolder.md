---

sidebar_position: 15
title: The scaffolder
description: Configure create-eigen-game and see what it generates.
---

# The scaffolder

`create-eigen-game` installs a game Worker and Flutter app in one directory.
Use the [quickstart](../getting-started/quickstart.md) for the first run.

## Prompts and flags

`pnpm create eigen-game my-game` derives the display name `My Game`, Dart
package `my_game` and type prefix `MyGame` from the lowercase kebab-case slug.

| Choice                                                   | Flag                            | Interactive default                 |
| -------------------------------------------------------- | ------------------------------- | ----------------------------------- |
| Android organization                                     | `--org <reverse-domain>`        | `com.example`                       |
| Initialize Git and commit                                | `--git`, `--no-git`             | Yes, outside an existing repository |
| [Android release workflows](../ship-it/store-release.md) | `--workflows`, `--no-workflows` | No                                  |
| Package manager                                          | `--package-manager npm\|pnpm`   | Inferred from npm or pnpm           |

The organization is the prefix. With `--org dev.studio`, the Android
`applicationId` is `dev.studio.my_game`. Choose carefully before the first Play upload.
Inside an existing repository the CLI skips Git initialization.

Firebase is optional. Pass `--firebase-project <id>` for
[push and telemetry](../ship-it/push.md) or run `npm run firebase:configure` later.

Without an interactive terminal, specify each unanswered choice. For example,

```bash
npx create-eigen-game my-game --org dev.studio --git --no-workflows --package-manager npm
```

## What it writes

```text
my-game/
├── package.json       # development, validation and deployment scripts
├── tool/              # launcher, local inbox and build tooling
├── server/            # Cloudflare Worker: the authoritative rules
└── app/               # Flutter app: the screens
```

The CLI installs dependencies, generates the contract and Dart payloads,
then moves the finished project into place. If optional Firebase setup
fails, the project stays on disk and you can retry that step.

The Worker permits install scripts for `esbuild` and `workerd`. The CLI
selects [compatible package versions](../reference/compatibility.md).
Run `create-eigen-game --version` to check the scaffolder version.

See [project layout](../reference/repository-model.md) for ownership and
generated files.

## Existing projects

You can use the public packages and generated `game-contract.json` without
adopting this layout. See [manual setup](../getting-started/manual-setup.md).
