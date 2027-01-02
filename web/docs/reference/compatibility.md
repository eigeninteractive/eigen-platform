---
sidebar_position: 3
title: Versions and compatibility
description: Match engine and Flutter releases and plan changes that installed apps can handle.
---

# Versions and compatibility

Choose a package line from the table when upgrading an existing game. For a
new game, [the scaffolder](#what-the-scaffolder-picks) selects a tested set.

:::info[Pre-1.0]
A new minor version can include breaking changes. Check the release notes
before upgrading across lines.
:::

## What pairs with what

{/* generated:compatibility-table, rewritten by scripts/sync-compatibility.mjs; do not edit between these markers */}

| Docs | Engine (`@eigeninteractive/*`) | Wire client (`eigen_api`) | Flutter integration (`eigen_flutter`) |
| --- | --- | --- | --- |
| **0.18.x** *(this version)* | `^0.18.0` | `^0.18.0` | `0.24.0` |
| 0.17.x | `^0.17.0` | `^0.17.0` | `0.23.0`, `0.22.0` |
| 0.16.x | `^0.16.0` | `^0.16.0` | `0.21.0` |
| 0.15.x | `^0.15.0` | `^0.15.0` | `0.20.2`, `0.20.1` |
| 0.14.x | `^0.14.0` | `^0.14.0` | `0.20.0`, `0.19.1`, `0.19.0`, `0.18.1` |
| 0.13.x | `^0.13.0` | `^0.13.0` | `0.18.0`, `0.17.1` |
| 0.12.x | `^0.12.0` | `^0.12.0` | `0.17.0`, `0.16.0` |
| 0.11.x | `^0.11.0` | `^0.11.0` | `0.15.1`, `0.15.0` |
| 0.10.x | `^0.10.0` | `^0.10.0` | `0.14.0`, `0.13.0` |
| 0.9.x | `^0.9.0` | `^0.9.0` | `0.12.0` |
| 0.8.x | `^0.8.0` | `^0.8.0` | `0.11.0` |
| 0.7.x | `^0.7.0` | `^0.7.0` | `0.10.0` |
| 0.6.x | `^0.6.0` | `^0.6.0` | `0.9.0`, `0.8.0` |
| 0.5.x | `^0.5.0` | `^0.5.0` | `0.7.0` |
| 0.4.x | `^0.4.0` | `^0.4.0` | `0.6.0` |
| 0.3.x | `^0.3.0` | `^0.3.0` | `0.5.0`, `0.4.1`, `0.4.0` |
| 0.2.x | `^0.2.0` | `^0.2.0` | `0.3.7`, `0.3.6`, `0.3.5`, `0.3.4`, `0.3.3`, `0.3.2`, `0.3.1`, `0.3.0`, `0.2.0` |
| 0.1.x | `^0.1.0` | `^0.1.0` | `0.1.0` |

{/* /generated:compatibility-table */}

The engine packages ship together. The generated Dart client `eigen_api`
carries the exact engine version from the OpenAPI document, even when a
release only changes the TypeScript API.

`eigen_flutter` versions its public widgets, providers and game interfaces
independently. The table groups published versions by their declared
`eigen_api` constraint and excludes retracted releases. Check the individual
package constraints for the minimum patch version. The shell and optional
Firebase adapter each declare an `eigen_flutter` dependency.

## What the scaffolder picks

```bash
npm create eigen-game@latest my-game
```

The scaffolder writes compatible npm and Dart dependency ranges. The generated
project pins the CLI that provides `eigen` commands. Upgrading that dependency
updates tooling. Your project owns its scripts, branding and deployment files.

The scaffolder publishes after the dependencies it installs are available.
During publication this table may show a new line before its CLI is available.
For a custom setup, see [manual setup](../getting-started/manual-setup.md).

## Which version changes?

| Change | Version to review |
| --- | --- |
| TypeScript or Dart APIs used to build the game | The affected package |
| HTTP or WebSocket behaviour | Engine and generated client |
| Rules, projections or game payloads | [Game schema](../build-a-game/versions.md) |
| Persisted data | D1, Durable Object or device database migrations |

An SDK upgrade alone does not change a game's rules version. Use the
[deployment checklist](../ship-it/deploy-the-worker.md#upgrading-a-deployed-game)
to verify a release against installed apps and stored games.

## The breaking axis is the minor, for now

For both npm and pub, `^0.16.0` accepts releases from 0.16.0 up to, but
excluding, 0.17.0. After 1.0, `^1.0.0` accepts compatible releases below 2.0.0.

## What a breaking bump means

An installed app can keep contacting a new Worker for months. Evaluate both
directions of the exchange.

- **Responses.** The generated client ignores additional fields and maps
  unfamiliar transport enum values to `unknownDefaultOpenApi`. This keeps
  decoding possible. If acting on the value would be unsafe, block that
  action and offer an update. Removing a field that older clients require,
  changing its type or changing its meaning breaks those clients.
- **Requests.** Keep accepting the inputs older apps send. A new mandatory
  field or enum value breaks them. Never send the unknown-value sentinel
  back to the Worker.
- **WebSockets.** Clients ignore unknown event kinds and decode session
  snapshots with the same model as HTTP. Keep sending complete sessions.
  A malformed session surfaces as a connection failure.
- **Game payloads.** A new move can change legal play. Follow the
  [rules versioning policy](../build-a-game/versions.md#what-counts-as-breaking)
  even if the move fits an existing transport field.

When adding behaviour, first accept the new requests while continuing to
serve existing clients. If a new response requires an app update, make the
compatible app available to the full audience before enabling that response.
An app in a staged rollout may be unavailable to some players.

## Scope of 1.x

Eigen is still pre-1.0. At 1.0, the compatibility commitment will cover
documented package entry points, game contracts and client protocol
behaviour. Internal modules, generated implementation details and the
shell's exact layout can change. Before removing a public API, document a
replacement and deprecate the old API in a compatible minor release.
Remove it in a major release. A package major alone never makes it safe
to discard stored games or stop serving installed clients.

## Reading the docs at the right version

The root docs follow the current engine line. For an older release, check
the package changelogs, versioned Dart API documentation and the matching
repository tag.
