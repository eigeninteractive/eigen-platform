import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/features/auth/providers/auth_controller.dart';
import 'package:eigen_shell/src/features/auth/presentation/screens/login_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('guest-only builds offer only explicit guest play', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            const AppConfig(
              branding: Branding(appName: 'Game'),
              engine: EngineConfig(apiBaseUrl: 'https://game.example'),
            ),
          ),
          authControllerProvider.overrideWithValue(const AsyncData<void>(null)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(Colors.teal),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PlayAsGuestButton), findsOneWidget);
    expect(find.byType(GoogleSignInButton), findsNothing);
    expect(find.text('Continue with email'), findsNothing);
    expect(find.text('Privacy Policy'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Play as guest'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets(
    'stays scrollable with usable legal links on compact large text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(
              const AppConfig(
                branding: Branding(
                  appName: 'Rock Paper Scissors',
                  seedColor: Colors.teal,
                ),
                engine: EngineConfig(
                  apiBaseUrl: 'https://example.test',
                  appHost: 'example.test',
                  googleClientId: 'example.apps.googleusercontent.com',
                  emailOtpEnabled: true,
                ),
              ),
            ),
            authControllerProvider.overrideWithValue(
              const AsyncData<void>(null),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(Colors.teal),
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(GoogleSignInButton), findsOneWidget);
      expect(find.text('Continue with email'), findsOneWidget);
      expect(find.byType(PlayAsGuestButton), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      for (final label in ['Terms of Service', 'Privacy Policy']) {
        final button = find.ancestor(
          of: find.text(label),
          matching: find.byType(TextButton),
        );
        expect(button, findsOneWidget);
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      }
    },
  );
}
