import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/features/auth/providers/auth_controller.dart';
import 'package:eigen_shell/src/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fakes.dart';

void main() {
  testWidgets('guest upgrade stays reachable at double text size', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            const AppConfig(
              branding: Branding(appName: 'Example'),
              engine: EngineConfig(
                apiBaseUrl: 'https://example.org',
                emailOtpEnabled: true,
              ),
            ),
          ),
          currentGameModuleProvider.overrideWithValue(SampleModule()),
          isAnonymousProvider.overrideWithValue(true),
          authControllerProvider.overrideWithValue(const AsyncData<void>(null)),
        ],
        child: const MaterialApp(home: Scaffold(body: SettingsScreen())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Save your progress'), findsOneWidget);
    final email = find.text('Continue with email');
    await tester.scrollUntilVisible(email, 160);
    await tester.pumpAndSettle();
    expect(email.hitTestable(), findsOneWidget);
  });
}
