# Changelog
## [0.10.0] - 2027-01-02
### Changed
- BREAKING: Choose Analytics, Crashlytics and FirebasePush independently. Collection defaults to off, including in release builds.

### Fixed
- Preserve game error handlers and contain Crashlytics reporting failures.

## [0.9.5] - 2027-01-01
### Changed
- Require the matching release of the platform dependencies.

## [0.9.4] - 2027-01-01
### Changed
- Require the matching release of the platform dependencies.

## [0.9.3] - 2026-12-31
### Changed
- Require the matching release of the platform dependencies.

## [0.9.2] - 2026-12-31
### Changed
- Require the matching release of the platform dependencies.

## [0.9.1] - 2026-12-31
### Changed
- Require the release of its sibling packages in this version.

## [0.9.0] - 2026-12-31
### Removed
- Remove Firebase Authentication and Google OAuth configuration. Messaging, analytics and crash reporting remain optional.

## [0.8.1] - 2026-12-29
### Changed
- Require the release of its sibling packages in this version.

## [0.8.0] - 2026-12-29
### Changed
- Require Flutter 3.50 and Android compile SDK 37 for local notifications.

## [0.7.3] - 2026-11-19
### Changed
- Require the release of its sibling packages in this version.

## [0.7.2] - 2026-11-19
### Changed
- Require the release of its sibling packages in this version.

## [0.7.1] - 2026-11-18
### Changed
- Require the release of its sibling packages in this version.

## [0.7.0] - 2026-10-29
### Changed
- Use released FlutterFire FID registration and acknowledgement streams across platforms; remove custom native and web compatibility adapters.
- Requires Firebase Core 5, Auth 7, Analytics 13, Crashlytics 6, Installations 0.5 and Messaging 17; registration uses the current FlutterFire APIs without a legacy fallback.

## [0.6.0] - 2026-10-12
### Changed
- Requires `firebase_core` 4.15.0, whose Firebase BoM 34.19.0 selects Messaging 25.1.3 for FID registration, so the Android plugin no longer exports a BoM of its own. Messaging 25.1.2 also fixes FCM registration failing with `FID_ALREADY_USED`.
- Requires the September FlutterFire releases (`firebase_messaging` 16.7.0, `firebase_auth` 6.7.0, `firebase_analytics` 12.6.0, `firebase_crashlytics` 5.4.0, `firebase_app_installations` 0.4.4) and `flutter_local_notifications` 22.3.2.

## [0.5.2] - 2026-10-12
### Changed
- Require the release of its sibling packages in this version.

## [0.5.1] - 2026-10-12
### Changed
- Require the release of its sibling packages in this version.

## [0.5.0] - 2026-09-17
### Changed
- Web sign-in stays on the popup and reports its interruptions: a closed or superseded popup, or a dismissed native account picker, is a cancellation, and a blocked popup is `AuthWindowBlockedException`.

## [0.4.0] - 2026-09-16
### Added
- `foregroundMessages`, the stream that lets the app sync when a push arrives while it is open.

## [0.3.2] - 2026-09-16
### Changed
- Require the release of its sibling packages in this version.

## [0.3.1] - 2026-09-15
### Changed
- Require the release of its sibling packages in this version.

## [0.3.0] - 2026-09-13
### Changed
- Require `eigen_flutter` 0.10.0. The 0.2.0 release as published pins the 0.9.x line, which no longer resolves beside it.

## [0.2.0] - 2026-09-09
- **Breaking.** Replace `runFirebaseEngineApp` with
`initializeEigenFirebase`, which initializes Firebase and returns provider
overrides. Applications compose those overrides through `eigen_shell` or
their own `EigenFlutterScope`; the Firebase adapter no longer owns or depends
on the first-party application shell.
- Resolve foreground-notification suppression through the provider-neutral
active-game resolver supplied by the application layer.
- Follow Firebase Messaging's native distinction between retryable and
permanent Android notification-permission denials.

## [0.1.0] - 2026-08-21
- Initial optional Firebase adapter package.
- Firebase Auth, bearer tokens, Analytics, Crashlytics, Cloud Messaging, and
Android notification resources compose above `eigen_flutter` ports.

[0.10.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.9.5...eigen_firebase-v0.10.0
[0.9.5]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.9.4...eigen_firebase-v0.9.5
[0.9.4]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.9.3...eigen_firebase-v0.9.4
[0.9.3]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.9.2...eigen_firebase-v0.9.3
[0.9.2]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.9.1...eigen_firebase-v0.9.2
[0.9.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.9.0...eigen_firebase-v0.9.1
[0.9.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.8.1...eigen_firebase-v0.9.0
[0.8.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.8.0...eigen_firebase-v0.8.1
[0.8.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.7.3...eigen_firebase-v0.8.0
[0.7.3]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.7.2...eigen_firebase-v0.7.3
[0.7.2]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.7.1...eigen_firebase-v0.7.2
[0.7.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.7.0...eigen_firebase-v0.7.1
[0.7.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.6.0...eigen_firebase-v0.7.0
[0.6.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.5.2...eigen_firebase-v0.6.0
[0.5.2]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.5.1...eigen_firebase-v0.5.2
[0.5.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.5.0...eigen_firebase-v0.5.1
[0.5.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.4.0...eigen_firebase-v0.5.0
[0.4.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.3.2...eigen_firebase-v0.4.0
[0.3.2]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.3.1...eigen_firebase-v0.3.2
[0.3.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.3.0...eigen_firebase-v0.3.1
[0.3.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.2.0...eigen_firebase-v0.3.0
[0.2.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_firebase-v0.1.0...eigen_firebase-v0.2.0
[0.1.0]: https://github.com/eigeninteractive/eigen-platform/tree/eigen_firebase-v0.1.0
