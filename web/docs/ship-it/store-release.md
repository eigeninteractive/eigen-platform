---

sidebar_position: 6
title: Store release
description: Android release hardening, the app's CI pipeline and its secrets, and the fastlane lanes that upload a binary and deliberately nothing else.
---

# Store release

Store packaging is app-owned. This page is the Android path, which is the one
that is wired. iOS submission is **not**: add an `ios` lane when you target it.

## Release hardening

Two independent mechanisms; enable both.

**R8** (`isMinifyEnabled` + `isShrinkResources` in
`android/app/build.gradle.kts`) shrinks and obfuscates the Java/Kotlin layer.
Only libraries that do not ship their own consumer rules need entries in
`proguard-rules.pro`. The Flutter engine, Play Core (`in_app_update` /
`in_app_review`), `google_sign_in` and `image_cropper` all bring their own, so
the file stays nearly empty by design. Adding redundant `-keep` rules there is
how it rots.

**Dart obfuscation** is a Flutter tool flag, not a Gradle setting, so it belongs
in the build command:

```bash
flutter build appbundle --release \
  --dart-define-from-file=app-config.json \
  --obfuscate --split-debug-info=build/debug-info/android/
```

The release workflow archives Dart deobfuscation symbols alongside the
bundle. Keep the symbols for each shipped version. For optional Crashlytics,
check mapping and symbol uploads separately before relying on crash reports.

## The app's CI

Pass `--workflows` at creation or run `npx create-eigen-game add workflows`
later for pull request and manual checks. No signing secrets are needed.
The checks run the same `check` and `build:web` commands as local development.

After configuring signing and Play, run `npx create-eigen-game add play-release`.
It adds only `release.yml`. If you customized `checks.yml`, keep its
`workflow_call` trigger. On every push to `main`,
the release workflow runs the checks, builds a signed bundle with
`github.run_number` as the version code and uploads it to internal testing.

Commit the public [app configuration](./configure.md#the-app) and add the
following repository secrets before the first release.

| Repository secret                                                   | Purpose                     |
| ------------------------------------------------------------------- | --------------------------- |
| `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD` | Sign Android uploads        |
| `GOOGLE_PLAY_JSON_KEY`                                              | Let fastlane upload to Play |

Before releasing, verify the [deployed game](./deploy-the-web-app.md).
If you enable Google sign-in, [register the signing certificates](./configure.md#google)
for each distribution channel.

## fastlane

- **`fastlane/`**: a `Fastfile` with `android internal` and `android production`
  lanes (`upload_to_play_store` with the built AAB), an `Appfile` with the
  `package_name`, and a `Gemfile` pinning the fastlane gem.
- For a new listing, create an upload key, grant the Play service account
  release access and complete the initial upload in Play Console before using fastlane.

**The lanes upload the binary only.** Both pass `skip_upload_metadata`,
`skip_upload_images` and `skip_upload_screenshots`, so the listing (icon,
feature graphic, screenshots, description) is maintained by hand in the Console
and CI will never overwrite it. That is deliberate: store copy changes on a
different cadence than code.

To flip it, drop assets into `fastlane/metadata/android/en-US/images/` and remove
the matching `skip_upload_*` flags. From then on the repo is the source of truth
and fastlane overwrites Console edits.

## Store assets

Play's requirements (512 × 512 icon, 1024 × 500 feature graphic, at least two
phone screenshots) tighten periodically, so confirm against Google's current spec
before a first submission rather than trusting a copy of it.

There is no screenshot automation. Capture from an emulator at a qualifying
resolution with `adb exec-out screencap -p > shot.png`, using a seeded account
with realistic games in progress. The same shots feed the game's website via
`site.screenshots`; see [Branding & the website](./branding.md).
