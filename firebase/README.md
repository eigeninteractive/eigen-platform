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
    push: const FirebasePush(
      vapidKey: firebaseVapidKey,
      onBackgroundMessage: backgroundMessageHandler,
    ),
  ),
);
```

Omit `push` to skip messaging. Pass `analyticsEnabled` and
`crashlyticsEnabled` separately when collection is permitted. Both default
to false. The generated app uses [independent build settings](https://eigeninteractive.com/docs/ship-it/push).
Crashlytics is native only. Firebase SDK dependencies are bundled together.

Configure a Flutter app and its optional sibling Worker from the app directory:

```bash
dart run eigen_firebase:configure_firebase --worker ../server
```

See [EigenInteractive documentation](https://eigeninteractive.com) for project
configuration and deployment.
