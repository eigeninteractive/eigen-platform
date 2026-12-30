import 'dart:async';

import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/features/game/presentation/screens/lobby_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:material_ui/material_ui.dart';

class _Lobby extends Fake implements GameRepository {
  final cursors = <String?>[];
  final requests = <Completer<GamesPage>>[];

  @override
  Future<GamesPage> getLobby({int limit = lobbyPageSize, String? cursor}) {
    cursors.add(cursor);
    final request = Completer<GamesPage>();
    requests.add(request);
    return request.future;
  }
}

Future<_Lobby> _openLobby(WidgetTester tester, {bool email = false}) async {
  final lobby = _Lobby();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: LobbyScreen()),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig(
            branding: const Branding(appName: 'Game'),
            engine: EngineConfig(
              apiBaseUrl: 'https://game.example',
              emailOtpEnabled: email,
            ),
          ),
        ),
        isAnonymousProvider.overrideWithValue(true),
        gameRepositoryProvider.overrideWithValue(lobby),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pump();
  return lobby;
}

void main() {
  testWidgets('guest-only games omit the locked Friends tab', (tester) async {
    await _openLobby(tester);
    expect(find.text('Friends'), findsNothing);
    expect(find.byTooltip('Refresh games'), findsOneWidget);
  });

  testWidgets('guests can find the registration prompt when enabled', (
    tester,
  ) async {
    await _openLobby(tester, email: true);
    await tester.tap(find.text('Friends'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('a refresh supersedes both the old rows and the old cursor', (
    tester,
  ) async {
    final lobby = await _openLobby(tester);
    await tester.tap(find.byTooltip('Refresh games'));
    await tester.pump();
    expect(lobby.cursors, [null, null]);

    lobby.requests.last.complete((games: <GameSummary>[], nextCursor: 'fresh'));
    await tester.pump();
    lobby.requests.first.complete((
      games: <GameSummary>[],
      nextCursor: 'stale',
    ));
    await tester.pumpAndSettle();

    void fetchNext() => tester
        .widget<PagedListView<String?, GameSummary>>(
          find.byType(PagedListView<String?, GameSummary>),
        )
        .fetchNextPage();
    fetchNext();
    fetchNext();
    expect(lobby.cursors, [null, null, 'fresh']);
    lobby.requests.last.complete((games: <GameSummary>[], nextCursor: null));
    await tester.pumpAndSettle();
    fetchNext();
    expect(lobby.requests, hasLength(3));
  });

  testWidgets('retry after a first-page error starts without a cursor', (
    tester,
  ) async {
    final lobby = await _openLobby(tester);
    lobby.requests.single.completeError(Exception('unavailable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    expect(lobby.cursors, [null, null]);
    lobby.requests.last.complete((games: <GameSummary>[], nextCursor: null));
    await tester.pumpAndSettle();
    expect(find.text('No open games right now'), findsOneWidget);
  });
}
