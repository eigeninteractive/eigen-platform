import 'package:eigen_shell/src/core/navigation/game_navigation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  for (final direct in [false, true]) {
    testWidgets(
      direct
          ? 'direct game closes to home'
          : 'game and replay return to the original tab',
      (tester) async {
        final router = GoRouter(
          initialLocation: direct ? '/game/abc' : '/history',
          routes: [
            for (final name in ['home', 'history'])
              GoRoute(path: '/$name', builder: (_, _) => Text(name)),
            GoRoute(
              name: 'game',
              path: '/game/:gameId',
              builder: (_, _) => const Text('board'),
              routes: [
                GoRoute(
                  name: 'replay',
                  path: 'replay',
                  builder: (_, _) => const Text('replay'),
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          WidgetsApp.router(
            color: const Color(0xff000000),
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();
        if (!direct) {
          router.openGame('abc');
          await tester.pumpAndSettle();
          if (kIsWeb) {
            expect(router.routeInformationProvider.value.uri.path, '/game/abc');
          }
          router.openGame('abc', replay: true);
          await tester.pumpAndSettle();
          expect(find.text('replay'), findsOneWidget);
          router.closeGame();
          await tester.pumpAndSettle();
        }
        expect(find.text('board'), findsOneWidget);
        router.closeGame();
        await tester.pumpAndSettle();
        expect(find.text(direct ? 'home' : 'history'), findsOneWidget);
      },
    );
  }
}
