# eigen_firebase

This optional package adds Cloud Messaging, Installations, Analytics and
Crashlytics. Better Auth in the game Worker handles sign-in and account deletion.
Use `npm run firebase:configure` in a generated game or configure the adapter
at your own composition root.

```dart
import 'package:eigen_firebase/eigen_firebase.dart';
import 'package:eigen_flutter/eigen_flutter.dart';
import 'package:eigen_shell/eigen_shell.dart';

await runEigenShell(
  module: gameModule,
  config: appConfig,
  initializeAdapter: () => initializeEigenFirebase(
    firebaseOptions: DefaultFirebaseOptions.currentPlatform,
    firebase: const FirebaseAdapterConfig(
      vapidKey: firebaseVapidKey,
    ),
    onBackgroundMessage: backgroundMessageHandler,
    telemetry: FirebaseTelemetryPolicy.releaseOnly(),
  ),
);
```

Telemetry defaults to disabled in the adapter. The generated game opts into
release builds with `FirebaseTelemetryPolicy.releaseOnly()`. Review this choice
against your app’s privacy policy.

Configure a Flutter app and its optional sibling Worker from the app directory:

```bash
dart run eigen_firebase:configure_firebase --worker ../server
```

See [EigenInteractive documentation](https://eigeninteractive.com) for project
configuration and deployment.
