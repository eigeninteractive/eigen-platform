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

const _key = String.fromEnvironment('FIREBASE_VAPID_KEY');
EigenAdapterInitializer get optionalServices => () => initializeEigenFirebase(
  firebaseOptions: DefaultFirebaseOptions.currentPlatform,
  firebase: const FirebaseAdapterConfig(vapidKey: _key),
  onBackgroundMessage: _onBackgroundMessage,
  telemetry: FirebaseTelemetryPolicy.releaseOnly(),
);

@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}
`,
  );
}
execFileSync("dart", ["format", path, "lib/firebase_options.dart"], { stdio: "inherit" });
const bootstrap = "web/flutter_bootstrap.js";
writeFileSync(bootstrap, readFileSync(bootstrap, "utf8").replace("// Optional push registration", 'void navigator.serviceWorker.register("firebase-messaging-sw.js", { scope: "/firebase-cloud-messaging-push-scope" });'));
