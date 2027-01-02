import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/core/navigation/widgets/shell_scaffold.dart';
import 'package:eigen_shell/src/features/social/providers/social_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('rail and drawer keep the current screen when resizing', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(700, 300));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final router = GoRouter(
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, navigationShell) =>
              ShellScaffold(navigationShell: navigationShell),
          branches: [
            _branch('/', 'Home body'),
            _branch('/lobby', 'Lobby body'),
            _branch('/history', 'History body'),
            _branch('/social', 'Social body'),
            _branch('/about', 'About body'),
            _branch('/settings', 'Settings body'),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isOfflineProvider.overrideWithValue(false),
          isAnonymousProvider.overrideWithValue(true),
          appConfigProvider.overrideWithValue(
            const AppConfig(
              branding: Branding(appName: 'Example'),
              engine: EngineConfig(apiBaseUrl: 'https://example.com'),
            ),
          ),
          incomingRequestsProvider.overrideWith(
            (_) async => const <FriendRequest>[],
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.extended, isFalse);
    expect(rail.scrollable, isTrue);
    expect(rail.leadingAtTop, isFalse);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Leave your guest account?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Home body'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(1024, 768));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
      isTrue,
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings body'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(320, 568));
    await tester.pumpAndSettle();
    expect(find.text('Settings body'), findsOneWidget);
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('History body'), findsOneWidget);
  });
}

StatefulShellBranch _branch(String path, String label) {
  return StatefulShellBranch(
    routes: [GoRoute(path: path, builder: (_, _) => Text(label))],
  );
}
