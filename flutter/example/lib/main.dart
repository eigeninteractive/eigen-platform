/// Connects the RPS module to the app shell and local Worker.
library;

import 'package:eigen_flutter/eigen_flutter.dart';
import 'package:eigen_shell/eigen_shell.dart';
import 'package:material_ui/material_ui.dart';

import 'rps.dart';

const _apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8787',
);
const _appHost = String.fromEnvironment('APP_HOST');

Future<void> main() async {
  await runEigenShell(
    // The game. One value, one line: the seam the whole framework is
    // built around.
    module: const RpsModule(),
    config: AppConfig(
      branding: const Branding(
        appName: 'Rock Paper Scissors',
        seedColor: Colors.teal,
      ),
      engine: EngineConfig(
        // Origin only: every route already carries its `/api/engine` prefix,
        // and the game socket is this same origin with the scheme swapped to
        // `wss`. These public build-time values are injected once here rather
        // than read throughout the framework.
        apiBaseUrl: _apiBaseUrl,
        googleClientId: const String.fromEnvironment('GOOGLE_CLIENT_ID'),
        emailOtpEnabled: const bool.fromEnvironment('EMAIL_OTP_ENABLED'),
        appHost: _appHost.isEmpty ? null : _appHost,
      ),
    ),
  );
}
