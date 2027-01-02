import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/core/navigation/providers/navigation_providers.dart';
import 'package:eigen_shell/features/about/presentation/screens/tutorial_screen.dart';
import 'package:eigen_shell/features/auth/providers/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/container.dart';
import '../../helpers/fakes.dart';

class _Module extends SampleModule {
  @override
  List<TutorialPage> get tutorialPages => [
    TutorialPage((context, _) => const Text('Welcome')),
    TutorialPage(
      (context, complete) =>
          FilledButton(onPressed: complete, child: const Text('Move')),
      requiresCompletion: true,
    ),
  ];
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> launch(WidgetTester tester, {bool denyStorage = false}) async {
    final container = makeContainer(
      overrides: [
        if (denyStorage)
          sharedPreferencesProvider.overrideWith(
            (ref) async => throw UnsupportedError('storage disabled'),
          ),
        appConfigProvider.overrideWithValue(
          const AppConfig(
            branding: Branding(appName: 'Test', logoBuilder: _logo),
            engine: EngineConfig(apiBaseUrl: 'https://example.org'),
          ),
        ),
        initialLocationProvider.overrideWithValue('/tutorial'),
        currentGameModuleProvider.overrideWithValue(_Module()),
        currentUserProvider.overrideWithValue(null),
        authControllerProvider.overrideWithValue(const AsyncData<void>(null)),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: container.read(goRouterProvider),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Skip reaches sign-in even if preferences cannot be saved', (
    tester,
  ) async {
    await launch(tester, denyStorage: true);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Test'), findsOneWidget);
  });

  testWidgets('learn before signing in, complete once and revisit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    expect(await shouldShowTutorial(), isTrue);
    await launch(tester);
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    expect(find.byIcon(Icons.pets), findsOneWidget);
    await tap('Next');
    expect(find.byIcon(Icons.pets), findsNothing);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Finish'))
          .onPressed,
      isNull,
    );
    await tap('Move');
    await tap('Back');
    await tap('Next');
    await tap('Finish');
    expect(find.text('Welcome to Test'), findsOneWidget);
    expect(find.byIcon(Icons.pets), findsOneWidget);
    expect(await shouldShowTutorial(), isFalse);
    final router = ProviderScope.containerOf(
      tester.element(find.text('Welcome to Test')),
      listen: false,
    ).read(goRouterProvider);
    router.push<void>('/tutorial');
    await tester.pumpAndSettle();
    await tap('Skip');
    expect(find.text('Welcome to Test'), findsOneWidget);
  });

  testWidgets('an invite bypasses first launch and survives sign-in', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/join/ABC123';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await launch(tester);
    final router = ProviderScope.containerOf(
      tester.element(find.text('Welcome to Test')),
      listen: false,
    ).read(goRouterProvider);
    expect(
      router.routeInformationProvider.value.uri.queryParameters['redirect'],
      '/join/ABC123',
    );
    expect(await shouldShowTutorial(), isTrue);
  });
}

Widget _logo(BuildContext context) => const Icon(Icons.pets);
