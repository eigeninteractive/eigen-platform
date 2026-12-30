# Contributing to the EigenInteractive platform

A protocol or game-contract change spans the server, generated Dart API,
Flutter runtime, examples and documentation. Update them in the same change.

## Setup

Use the Node version in [server/.nvmrc](server/.nvmrc), the pnpm version in
[`packageManager`](package.json) and the Flutter SDK in
[flutter/.fvmrc](flutter/.fvmrc). Put Flutter's bundled Dart SDK and JDK 21
on your `PATH`. The JDK is needed for API generation and Android builds.

From the repository root, install the Node dependencies for the example's
service worker, server and documentation, then resolve the Dart workspace:

```bash
pnpm install --frozen-lockfile
pnpm --dir server install --frozen-lockfile
pnpm --dir web install --frozen-lockfile
flutter pub get
```

The [pub workspace](pubspec.yaml) includes the example and generated API.
Run `flutter pub get` again after changing any pubspec. Pub resolves sibling
packages locally and checks their declared version constraints. Keep
`dependency_overrides` out of workspace members so incompatible ranges fail
during development.

## Validation

Run the complete checks before handoff:

```bash
./tool/check.sh all
```

For a focused run, replace `all` with a target from [the check script](tool/check.sh).
For example, `./tool/check.sh flutter` tests the Flutter integration and builds
the example for web. `./tool/check.sh scaffold android` builds a fresh Android
game against the checkout. See the [CI workflow](.github/workflows/checks.yml)
for the environments used by each job.

Commit generated files with their sources. Generation checks detect changed,
missing and unexpected output. Use a clean checkout for the full run.
The Dart publish dry runs flag uncommitted package changes, including README
edits.

## Markdown

From the repository root, run `pnpm --dir web format:md` to format authored
Markdown across the repository or `pnpm --dir web check:md` to check it.
The web CI job runs the same check.

These commands use the Biome installed in `web/` with its default formatting,
including for supported code fences. The `!!**/biome.json` pattern in
`biome.markdown.json` keeps the server and web code settings out of this pass.
MDX, generated references, Changesets and release changelogs stay with their
respective tools.

## Scope and history

Read the nested `AGENTS.md` and `CONTRIBUTING.md` before changing a component.
Do not rewrite imported history or mutate the archived predecessor remotes. The
archive refs and import anchors are described in
`docs/architecture/0000-monorepo-import.md`.

## Release notes

Add a Changeset when a published npm package change under `server/` should
produce a release and changelog entry:

```bash
(cd server && pnpm changeset)
```

Do not add a Changeset for tests, comments, CI, documentation, or internal
refactors that should not release a package. User-visible changes to any of the
five hand-written Dart packages need an entry in that package's changelog. Use
`cider --project-root=<package-path> log <type> "<description>"`; do not edit
package versions.

Write those entries with `cider` rather than by hand. Its parser recognises a
section heading only as `## [Unreleased]` or `## [X.Y.Z] - YYYY-MM-DD` whose
bracketed label resolves to a link definition at the foot of the file. A heading
that misses either rule is not rejected: it is demoted to ordinary text, and the
next rewrite folds every entry below it into the neighbouring release. The loss
is silent and the file still reads correctly to a human, which is why
`tool/check-dart-releases.mjs` checks for it.

Maintainers release through the root workflow described in
[`docs/operations/releases.md`](docs/operations/releases.md); contributors do
not edit package versions or create release tags.
