# Contributing to the server workspace

This workspace contains the TypeScript engine packages, the game scaffolder,
the generated `eigen_api` Dart client and the RPS reference Worker.

Game-implementor documentation lives at
[eigeninteractive.com](https://eigeninteractive.com). This guide is for people
changing engine code. Repository-wide setup starts in
[`../CONTRIBUTING.md`](../CONTRIBUTING.md), and release operations live in
[`../docs/operations/releases.md`](../docs/operations/releases.md).

## Getting set up

Follow the [platform setup](../CONTRIBUTING.md#setup), then run these commands
from `server/`:

```bash
pnpm -r build
pnpm -r test
pnpm -r typecheck
pnpm exec biome check .
```

Build before typechecking or testing: workspace packages resolve each other
through their published `exports`, which point at `dist`.

That is also true of a game repository pointed at this checkout, so while you
are changing the engine, leave a watcher running rather than rebuilding by
hand. A forgotten `pnpm -r build` means the game is testing a stale engine,
which fails as a puzzle rather than as an error:

```bash
pnpm dev          # tsdown --watch in every library, rebuilds in milliseconds
```

`dist` is deliberately not cleaned between watch rebuilds. It is emptied and
rewritten on a one-shot `pnpm -r build`, which has no concurrent reader; during
a watch a linked game does, and a reader that arrives mid-rebuild would find
nothing there at all.

Wrangler simulates Durable Objects, D1, R2 and cron locally. The test suite
uses a test-only verifier for engine fixtures and exercises Better Auth
separately against local D1.

To run the reference Worker, copy `server/examples/rps/.dev.vars.example` to
`.dev.vars` in the same directory. Run `pnpm dev` and `pnpm inbox` there in
separate terminals. Follow the [example guide](../flutter/example/README.md#running-it)
to play as a guest or sign in by email without external credentials.

## Branching

`main` is the only branch that releases. Its pull-request and check requirements
are recorded in
[`../docs/operations/rulesets.md`](../docs/operations/rulesets.md).

## The CI gate

Run `./tool/check.sh server` from the repository root for lint, builds,
typechecking, tests, packaging and the following generation checks.

| Guard                            | Run locally                                        |
| -------------------------------- | -------------------------------------------------- |
| OpenAPI document                 | `pnpm openapi`                                     |
| Dart REST client                 | `pnpm dart-client`                                 |
| D1 and Durable Object migrations | the `db:generate:*` command for the changed schema |
| Worker binding types             | `pnpm run cf-typegen` in the affected Worker       |

If a drift guard fails, run the command it names and commit the result. Never
hand-edit generated artifacts to make the check pass.

## Running the scaffolder from source

Publishing to npm is not part of the loop. Build it and run the CLI directly,
with the same arguments as `pnpm create eigen-game`:

```bash
pnpm --filter create-eigen-game build
node packages/create-eigen-game/dist/cli.js ../my-game
```

The generated project resolves the engine from npm, which is what you want while
iterating on the CLI and its templates: it is exactly what a user gets.

To test the templates against the engine in your working tree instead (an
unreleased engine change, seen from a game author's side) run the CI gate,
which scaffolds into a temporary directory using local engine and Dart packages.
Install the [browser dependencies](../CONTRIBUTING.md#validation) first.

```bash
pnpm -r build
node packages/create-eigen-game/scripts/scaffold-e2e.mjs
```

## The generated Dart client

`clients/dart` is the published `eigen_api` package. It is generated from
`packages/server/openapi.json` and committed so every wire change produces a
reviewable Dart diff in the same pull request.

After changing a route or wire schema, run:

```bash
pnpm openapi
pnpm dart-client
```

The Dart generator uses the pinned OpenAPI Generator version in
`openapitools.json` through `pnpm dlx`; it therefore needs a JDK on `PATH`.
Everything under `clients/dart` is generated except:

- `pubspec.yaml`
- `analysis_options.yaml`
- `.openapi-generator-ignore`

The generation script stamps the Dart package and OpenAPI document from
`@eigeninteractive/server`'s version. Do not edit generated source or version
fields by hand.

Generated response enums contain `unknownDefaultOpenApi`. Code that exhaustively
switches over one must handle that read-side sentinel, normally by surfacing an
update-required state. It must never be serialized back to the server.

## Describing your change

The four engine packages use Changesets and share one fixed version.
`create-eigen-game` uses Changesets too but versions on its own, so a change to
the scaffolder or its templates releases only the scaffolder. Add a changeset in
the pull request that introduces a user-visible change:

```bash
pnpm changeset
```

Write the line package consumers should read. Do not add a Changeset for purely
internal work that should not release a package.

While packages are pre-1.0, choose:

| Change                 | Changeset bump |
| ---------------------- | -------------- |
| Breaking               | `minor`        |
| Additive or corrective | `patch`        |

Do not choose `major` before a deliberate 1.0 stability release. Changesets
applies the requested bump literally; it does not translate SemVer rules for
0.x packages.

Adding a response-enum member is normally additive because the generated Dart
client has an unknown-value sentinel. Removing or renaming a member remains
breaking, as does requiring an existing client to send a newly added request
value. The release-order implications are covered in
[`../docs/operations/releases.md`](../docs/operations/releases.md#publication-order).

## Changes that cross workspaces

`../web` contains the OpenAPI and TypeScript references. Root validation checks
their generated content, while authored prose still needs to change with the
behavior it explains.

The RPS twin fixture crosses the server and Flutter workspaces:

```text
examples/rps/src/module/fixtures/v1/rps.json
flutter/example/fixtures/v1/rps.json
```

A rules change that affects fixtures must regenerate and validate the Dart copy
in the same platform commit. The `obs` field is the acting seat's observation;
omitting it means the observation and state are identical.

## Documentation changes

Public behavior belongs in the task-first guides in
[`../web`](../web), with the
TypeScript and Dart halves on the same page. Package API detail belongs in
TSDoc on the exported declaration so `pnpm sync-api` can regenerate the
reference.

Repository-development instructions belong here. Privileged operational
instructions belong in [MAINTAINERS.md](MAINTAINERS.md).
