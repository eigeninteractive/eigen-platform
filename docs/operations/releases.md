# Release operations

This is the source of truth for publishing the EigenInteractive platform from
`eigeninteractive/eigen-platform`. Package registries authorize this repository
directly. GitHub stores no npm or pub.dev publishing credential.

## What is published

| Artifact                    | Source                              | Registry   | Versioning                   |
| --------------------------- | ----------------------------------- | ---------- | ---------------------------- |
| `@eigeninteractive/rules`   | `server/packages/rules`             | npm        | fixed engine group           |
| `@eigeninteractive/kernel`  | `server/packages/kernel`            | npm        | fixed engine group           |
| `@eigeninteractive/server`  | `server/packages/server`            | npm        | fixed engine group           |
| `@eigeninteractive/testkit` | `server/packages/testkit`           | npm        | fixed engine group           |
| `create-eigen-game`         | `server/packages/create-eigen-game` | npm        | independent                  |
| `eigen_api`                 | `server/clients/dart`               | pub.dev    | follows the engine group     |
| `eigen_client`              | `dart/eigen_client`                 | pub.dev    | independent                  |
| `eigen_codegen`             | `dart/eigen_codegen`                | pub.dev    | independent                  |
| `eigen_flutter`             | `flutter`                           | pub.dev    | independent                  |
| `eigen_shell`               | `shell`                             | pub.dev    | independent first-party app  |
| `eigen_firebase`            | `firebase`                          | pub.dev    | independent optional adapter |
| Implementor documentation   | `web`                               | Cloudflare | continuous from `main`       |

The four engine npm packages move together because their public types and
runtime are tightly coupled. `eigen_api` carries the same version as the engine
whose HTTP contract generated it. The scaffolder and the five hand-written Dart
packages have independent versions, including bumps for new dependency floors.

## Release flow

1. Merge the implementation with [Changesets and Cider entries](../../CONTRIBUTING.md#release-notes).
   Keep versions and tags out of this PR.
2. **Release platform** runs **Platform checks** on the push to `main`.
   Once checks pass, it verifies the previous versions in both registries and opens or refreshes
   **Release platform packages** on `release/platform`.
3. Review one diff for versions, dependency ranges, changelogs, generated API,
   scaffolder defaults and the compatibility table. The release bot's PR runs
   the manifest and web checks. Merge it when ready to publish.
4. After **all** checks pass on the merged commit, the same workflow publishes
   the changed versions at that SHA. Monitor **Release platform** and the
   tag-triggered **Publish Dart package** runs through final verification.

The planning script previews Changesets' engine version first. Melos updates
independent Dart versions and their dependent constraints while the workspace
still resolves. Cider releases the corresponding notes. Changesets then versions
npm packages once, including any generated scaffolder update. An engine release
regenerates the wire client and references. Crossing a compatibility line also
releases both direct Dart consumers, even without hand-written changes.

The docs site follows `main`, so the table can show a planned release during
publication. [Freezing a docs line](../../web/CONTRIBUTING.md#freezing-a-line)
is a separate decision.

## Publication order

Workspace checks resolve local packages, including unpublished versions. A
fresh game needs public versions. `pnpm pack` converts the engine's
`workspace:*` dependencies to exact versions. The release job waits for each
required version in the public package index before proceeding.

1. Publish `rules`, then `kernel`, then `server` and `testkit` together.
2. Tag the generated `eigen_api` and independent `eigen_codegen` when changed.
3. Release `eigen_client`, then `eigen_flutter`, then `eigen_shell` and
   `eigen_firebase` together. Each Dart tag starts its own pub.dev job.
4. Publish `create-eigen-game` once the versions it installs are visible.
5. A separate read-only job checks the compatibility table against pub.dev,
   scaffolds a game from the exact public CLI version and checks the installed
   CLI, rules, server, testkit and hosted Dart dependencies. It also checks
   branding, contract generation and Flutter analysis. The optional Firebase
   adapter is checked in the registry separately.

Registry propagation varies. The coordinator polls with backoff for up to
15 minutes per package within the job timeout. It skips unchanged packages
after checking availability. The GitHub App creates release PRs and tags so
their events trigger downstream workflows. Registry credentials come from OIDC.
The npm publish job stays in `release.yml`. Running checks from that workflow
keeps npm provenance and the checked source on the same push SHA.

A project enforcing a [strict minimum release age](https://pnpm.io/settings/dependency-resolution#minimumreleaseagestrict)
can reject a newly published package until its configured delay expires.
Keep that policy intact. The default pnpm policy permits a fresh version
when no older one satisfies the requested range.

## Recovery

- **Preparation failed.** Inspect the checked SHA and notes. Rerun the failed
  job for the current `main`, or merge a correction to refresh the PR.
- **A Dart tag exists but the upload failed.** Inspect and rerun that tag's
  **Publish Dart package** job. Once public, rerun the failed coordinator job
  at the same SHA. A tag already pointing there is reused.
- **Upload timed out.** Check the exact version on npm or pub.dev and the
  publishing logs before retrying. Rerun failed jobs on the original run.
  Keep tags intact. Never replace a published version or move a conflicting tag.
- **Public install failed.** If registry metadata is still propagating, rerun
  verification. Fix a broken published package with a new release.

## Before declaring 1.0

Validate two independently maintained games through an upgrade. Complete
the [deployment rehearsal](../../web/docs/ship-it/deploy-the-worker.md#pilot-and-recovery)
and [storefront acceptance](https://github.com/eigeninteractive/eigen-platform/issues/87)
on isolated resources. Check [upstream blockers](../blockers.md), agree on
the supported [public surface](../../web/docs/reference/compatibility.md#scope-of-1x)
and test a published scaffold without workspace overrides. Record evidence
in the release PR.

## Required GitHub configuration

The repository must remain public for npm provenance. Configure these values at
the organization or repository level:

| Kind             | Name                      | Purpose                                      |
| ---------------- | ------------------------- | -------------------------------------------- |
| Actions variable | `RELEASE_APP_CLIENT_ID`   | Client ID of the Eigen Release GitHub App    |
| Actions secret   | `RELEASE_APP_PRIVATE_KEY` | PEM private key for that App                 |
| Environment      | `npm`                     | npm trusted-publishing identity boundary     |
| Environment      | `pub.dev`                 | pub.dev trusted-publishing identity boundary |

The App needs **Contents: read and write** and **Pull requests: read and
write** on `eigen-platform`. Use the client ID, not the numeric App ID. It needs
no administration permission or ruleset bypass.

## Registry trusted-publisher configuration

These are the active registry bindings. Registry forms do not validate every
value when saved, so preserve them exactly.

### npm

For each of these package pages, open **Settings → Trusted Publisher**, choose
**GitHub Actions**, and replace the previous repository connection:

- `@eigeninteractive/rules`
- `@eigeninteractive/kernel`
- `@eigeninteractive/server`
- `@eigeninteractive/testkit`
- `create-eigen-game`

Use the same values for all five:

```text
Organization or user: eigeninteractive
Repository:           eigen-platform
Workflow filename:    release.yml
Environment name:     npm
Allowed actions:      npm publish
```

The workflow filename is only the basename, not
`.github/workflows/release.yml`. Each package permits one trusted publisher, so
editing/replacing the old entry is the cutover.

After the first successful release, set **Publishing access** to **Require
two-factor authentication and disallow tokens** and revoke any obsolete
automation token. Keep an owner account's interactive recovery access.

### pub.dev

Configured per package by **tag pattern**, not by workflow file, so the single
`publish-dart.yml` that serves all six patterns needs no change here.

Open **Admin → Automated publishing** for each package and replace the previous
GitHub repository:

`eigen_api`:

```text
Repository:  eigeninteractive/eigen-platform
Tag pattern: eigen_api-v{{version}}
Environment: pub.dev (required)
```

`eigen_flutter`:

```text
Repository:  eigeninteractive/eigen-platform
Tag pattern: eigen_flutter-v{{version}}
Environment: pub.dev (required)
```

`eigen_client`:

```text
Repository:  eigeninteractive/eigen-platform
Tag pattern: eigen_client-v{{version}}
Environment: pub.dev (required)
```

`eigen_codegen`:

```text
Repository:  eigeninteractive/eigen-platform
Tag pattern: eigen_codegen-v{{version}}
Environment: pub.dev (required)
```

`eigen_firebase`:

```text
Repository:  eigeninteractive/eigen-platform
Tag pattern: eigen_firebase-v{{version}}
Environment: pub.dev (required)
```

`eigen_shell`:

```text
Repository:  eigeninteractive/eigen-platform
Tag pattern: eigen_shell-v{{version}}
Environment: pub.dev (required)
```

Pub.dev requires a tag-triggered GitHub Actions identity and the version in the
tag must match `pubspec.yaml`. Separate patterns are mandatory for packages
published from the same repository.

Pub.dev cannot establish trusted publishing for a package that does not exist
yet. All six packages now have their initial publication, so later versions use
GitHub OIDC.

## Primary references

- [npm trusted publishing](https://docs.npmjs.com/trusted-publishers/)
- [pub.dev automated publishing](https://dart.dev/tools/pub/automated-publishing)
