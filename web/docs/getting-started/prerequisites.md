---

sidebar_position: 1
title: Prerequisites
description: Install the tools for local play, Android builds and deployment.
---

# Prerequisites

Use Node.js 24, npm or pnpm, Flutter 3.50 or later with Dart 3.14 or later,
and Chrome. Run `flutter doctor` to check the SDK and device setup.
The scaffold installs Wrangler into the project.

## To write and test game rules

Install Node.js and use the package manager chosen at scaffold time. The
Worker tests use local storage and local Durable Objects. Flutter tests
exercise the presentation rules against the same fixtures.

## To run the app

Use `npm run dev` from a generated game. Local accounts and the email inbox
work without external services. To run on Android, install the Android SDK,
accept its licences and start an emulator before `npm run dev:android`.

## To deploy it

Use a Cloudflare account and a game origin. See [configuration](../ship-it/configure.md)
for required secrets and optional Google and email sign-in.
The Firebase and FlutterFire CLIs are only needed for optional
[push and telemetry](../ship-it/push.md).

## Check everything at once

Run `npm run doctor` inside a generated game. For a new project, follow
the [quickstart](./quickstart.md).
