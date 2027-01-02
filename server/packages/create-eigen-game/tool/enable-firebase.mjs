// Run from app/. The scaffolder has already run FlutterFire.
import { execFileSync } from "node:child_process";
import { readFileSync, writeFileSync } from "node:fs";

if (process.argv[2] === "--configure") {
  execFileSync("dart", ["run", "eigen_firebase:configure_firebase", "--worker", "../server", ...process.argv.slice(3)], { stdio: "inherit" });
}
const path = "lib/optional_services.dart";
if (readFileSync(path, "utf8").includes("const EigenAdapterInitializer? optionalServices = null;")) {
  writeFileSync(
    path,
    `import 'package:eigen_firebase/eigen_firebase.dart';
import 'package:eigen_shell/eigen_shell.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

EigenAdapterInitializer get optionalServices => () => initializeEigenFirebase(
  firebaseOptions: DefaultFirebaseOptions.currentPlatform,
  analyticsEnabled: const bool.fromEnvironment('FIREBASE_ANALYTICS_ENABLED'),
  crashlyticsEnabled: const bool.fromEnvironment('FIREBASE_CRASHLYTICS_ENABLED'),
  push: const bool.fromEnvironment('FIREBASE_PUSH_ENABLED')
      ? const FirebasePush(
          vapidKey: String.fromEnvironment('FIREBASE_VAPID_KEY'),
          onBackgroundMessage: _onBackgroundMessage,
        )
      : null,
);

@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}
`,
  );
}
execFileSync("dart", ["format", path, "lib/firebase_options.dart"], { stdio: "inherit" });
