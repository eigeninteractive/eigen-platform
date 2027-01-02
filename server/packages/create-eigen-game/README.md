# <img src="https://eigeninteractive.com/brand/favicon-32.png" width="16" align="top"> create-eigen-game

Creates one repository containing an EigenInteractive Cloudflare Worker and
Flutter app:

```sh
pnpm create eigen-game my-game
# or
npm create eigen-game@latest my-game
```

The destination basename is the one required lowercase kebab-case slug. The CLI
derives the display name (`My Game`), Dart package name (`my_game`), and type
prefix (`MyGame`) from `my-game`; there is no separate name or prefix input.

The CLI asks for missing choices. Firebase is opt-in and has no prompt.

| Question                                                               | Flag                            |
| ---------------------------------------------------------------------- | ------------------------------- |
| The Android organization, which prefixes the permanent `applicationId` | `--org <reverse-domain>`        |
| Optional Firebase messaging and telemetry                              | `--firebase-project <id>`       |
| Initialise a repository and commit the scaffold                        | `--git`, `--no-git`             |
| Add GitHub pull request checks                                         | `--workflows`, `--no-workflows` |
| Which package manager the generated scripts use                        | `--package-manager npm\|pnpm`   |

Run `npm run dev` or `pnpm run dev` in the generated game. The CLI infers
the package manager from the invoking command. For non-interactive runs,
supply `--org`, the Git choice and the workflow choice.

See the [quickstart](https://eigeninteractive.com/docs/getting-started/quickstart)
for local play, [the scaffolder](https://eigeninteractive.com/docs/how-it-works/the-scaffolder)
for CLI options and [deployment](https://eigeninteractive.com/docs/ship-it/deploy-the-worker)
for production setup.

## What it creates

- `server/` holds the authoritative rules, Worker and shared fixtures.
- `app/` holds the Flutter app for Android and web.
- The root scripts run both halves, regenerate the contract and validate
  generated files. Use `npm run check` or `pnpm run check` before committing.

## Documentation

- [Manual setup and split repositories](https://eigeninteractive.com/docs/getting-started/manual-setup)
- [Deploy the web app](https://eigeninteractive.com/docs/ship-it/deploy-the-web-app)
- [The game contract](https://eigeninteractive.com/docs/build-a-game/the-contract)
