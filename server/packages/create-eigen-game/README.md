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

Everything else is asked. Each question has exactly one flag that answers it,
so passing the flag skips the question:

| Question                                                                   | Flag                                       |
| -------------------------------------------------------------------------- | ------------------------------------------ |
| The Android/iOS organization, which prefixes the permanent `applicationId` | `--org <reverse-domain>`                   |
| Which Firebase project to configure against, or whether to skip it         | `--firebase-project <id>`, `--no-firebase` |
| Initialise a repository and commit the scaffold                            | `--git`, `--no-git`                        |
| Emit the GitHub Actions workflows                                          | `--workflows`, `--no-workflows`            |
| Which package manager the generated scripts use                            | `--package-manager npm\|pnpm`              |

The package manager is only asked when nothing else can say. `npm create` and
`pnpm create` both announce themselves. The Firebase question only appears when
the `firebase` and `flutterfire` CLIs are not both installed and signed in, and
its default is to stop rather than scaffold, since a scaffolded app throws
`Firebase is not configured` at launch until a project is connected.

With no terminal to ask on (CI, a pipe, an agent session) an unanswered
question is an error rather than a default chosen where nobody can see it, and
the message prints the whole command to re-run with each default filled in.
`--org` is why: `com.example.my_game` is permanent once Google Play has taken
an upload.

The generated project has two application-owned halves:

```text
my-game/
├── server/   # authoritative TypeScript rules and Cloudflare Worker
└── app/      # generated Dart payloads and handwritten Flutter presentation
```

The scaffolder creates the Flutter shell explicitly for Android and web,
installs both halves, emits `server/game-contract.json`, and
generates the initial Dart payload types and typed rules base. Engine
repositories remain ordinary npm/pub.dev dependencies and are not cloned.
It also supplies a starter v1 twin fixture, a Vitest runner, a Flutter fixture
runner, watch-mode rules tests, and generated-contract drift checks. At the
generated repository root, `pnpm run contract` (or `npm run contract`) emits
the TypeScript contract and regenerates the Dart payloads in one command;
`contract:check` checks both artifacts without rewriting them.

`pnpm run deploy` (or npm) is similarly whole-project: it builds Flutter web
into the Worker's Static Assets directory, applies D1 migrations, and deploys
one same-origin Worker. The Flutter app lives at `/`; the generated native
install page lives at `/download`. Both Android and web builds read the same
public values from `app/app-config.json` through Flutter's native
`--dart-define-from-file` support.

## Template architecture

`templates/worker` is a valid standalone Cloudflare C3-style Worker template:
it contains its own `package.json`, `wrangler.jsonc`, TypeScript entry point,
generated Wrangler types, and game module. The combined CLI renders that same
template under `server/`; it does not maintain a second Worker skeleton.
The template approves only the `esbuild` and `workerd` install scripts that its
toolchain requires, using npm's `allowScripts` in `package.json` and pnpm's
`allowBuilds` in `pnpm-workspace.yaml`; npm explicitly declines the unnecessary
optional `fsevents` fallback build.

`templates/app-overlay` is applied after
`flutter create --empty --platforms android,web`. It supplies the Firebase
Messaging service worker, the narrowly scoped Flutter bootstrap that registers
it before app startup, and one setup command that runs FlutterFire and derives
the worker's public Firebase configuration from the Web app FlutterFire
selected. Implementors never copy those identifiers into JavaScript by hand.
`eigen_shell` bundles and loads the Cropper.js assets required by
`image_cropper` on web, so generated apps do not carry their own copy or
configure `web/index.html`.
On Android, `eigen_firebase` supplies FID messaging configuration through its
plugin manifest and native dependency graph; the scaffolder does not edit the
application manifest or `gradle.properties`. It sets a compile SDK floor of 37 and
enables the core-library desugaring required by `flutter_local_notifications`, because an
Android library cannot supply that compiler setting transitively. The CLI then
uses `flutter pub add` and the public
`eigen_codegen:generate_payloads` executable instead of editing Flutter's
generated YAML by hand.

The public CLI intentionally has no server-only or app-only modes.

The Worker directly depends on both `@eigeninteractive/rules` and
`@eigeninteractive/server`. Rules is the pure contract the game implements and
the shared peer identity used by server/kernel/testkit; server is the
Cloudflare runtime. Server deliberately does not re-export the rules surface.

## Documentation

- [Quickstart](https://eigeninteractive.com/docs/getting-started/quickstart)
- [Manual setup and split repositories](https://eigeninteractive.com/docs/getting-started/manual-setup)
- [Deploy the web app](https://eigeninteractive.com/docs/ship-it/deploy-the-web-app)
- [The game contract](https://eigeninteractive.com/docs/build-a-game/the-contract)
