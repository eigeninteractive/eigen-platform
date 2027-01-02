import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/features/game/providers/replay_controller.dart';
import 'package:eigen_shell/src/features/social/providers/social_providers.dart';
import 'package:eigen_shell/src/features/rating/providers/rating_providers.dart';
import 'package:eigen_shell/src/features/social/presentation/widgets/player_profile_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../helpers/replica.dart';

const _playerId = 'player-1';
const _gameId = 'game-12345678';

const _config = AppConfig(
  branding: Branding(appName: 'Test'),
  engine: EngineConfig(apiBaseUrl: 'https://example.test'),
);

final _game = GameSummary(
  id: _gameId,
  seq: 0,
  createdBy: null,
  status: GameStatus.finished,
  access: GameAccess.public,
  origin: GameOrigin.online,
  schemaVersion: 1,
  config: const <String, dynamic>{},
  turnSeconds: null,
  budgetSeconds: null,
  incrementSeconds: null,
  rated: false,
  ratingPool: null,
  minPlayers: 2,
  maxPlayers: 2,
  shortCode: 'ABC123',
  pendingPlayers: null,
  turnDeadline: null,
  outcomes: null,
  finishedAt: 1,
  createdAt: 0,
  updatedAt: 1,
  participants: const [],
);

Future<void> _pump(WidgetTester tester, GoRouter router) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...withoutReplica(),
        // What the panel needs from the replica is the relationship, and
        // stating it keeps a friend lookup out of a routing test.
        friendStatusProvider(targetId: _playerId)
            .overrideWith((ref) async => FriendStatus.none),
        appConfigProvider.overrideWithValue(_config),
        // Both variants: these tests open the panel for a bot and for a human.
        seatIdentityProvider(userId: _playerId)
            .overrideWith((ref) async => _tester),
        seatIdentityProvider(botId: _playerId)
            .overrideWith((ref) async => _tester),
        playerRatingsProvider(_playerId)
            .overrideWith((ref) => Stream.value(const [])),
        playerPublicFinishedGamesProvider(playerId: _playerId)
            .overrideWith((ref) async => [_game]),
        // The replay screen itself is not what these tests are about; without
        // this it would reach for the frames of a game no replica holds.
        replayFramesProvider(gameId: _gameId)
            .overrideWith((ref) async => const []),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(Colors.teal),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final _tester = Player(
  id: _playerId,
  username: 'tester',
  displayName: 'Test Player',
  avatarUrl: null,
  isAnonymous: false,
);

Widget _replayPage(GoRouterState state) => Scaffold(
  body: Center(child: Text('Replay ${state.pathParameters['gameId']}')),
);

void main() {
  testWidgets('embedded replay preserves the containing profile route', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => context.pushNamed('profile'),
                child: const Text('Open profile'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/profile',
          name: 'profile',
          builder: (context, state) => const Scaffold(
            body: Column(
              children: [
                Text('Embedded profile'),
                Expanded(
                  child: PlayerProfilePanel(
                    playerId: _playerId,
                    type: SeatTypeEnum.bot,
                  ),
                ),
              ],
            ),
          ),
        ),
        GoRoute(
          path: '/replay/:gameId',
          name: 'replay',
          builder: (context, state) => _replayPage(state),
        ),
      ],
    );
    addTearDown(router.dispose);
    await _pump(tester, router);

    await tester.tap(find.text('Open profile'));
    await tester.pumpAndSettle();
    final gameRow = find.text('Game #game-123');
    await tester.ensureVisible(gameRow);
    await tester.tap(gameRow);
    await tester.pumpAndSettle();
    expect(find.text('Replay $_gameId'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Embedded profile'), findsOneWidget);
  });

  testWidgets('modal replay dismisses the sheet before navigating', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => showPlayerProfileSheet(
                  context,
                  playerId: _playerId,
                  type: SeatTypeEnum.bot,
                ),
                child: const Text('Open sheet'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/replay/:gameId',
          name: 'replay',
          builder: (context, state) => _replayPage(state),
        ),
      ],
    );
    addTearDown(router.dispose);
    await _pump(tester, router);

    await tester.tap(find.text('Open sheet'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);

    final gameRow = find.text('Game #game-123');
    for (var i = 0; i < 3 && gameRow.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
      await tester.pumpAndSettle();
    }
    expect(gameRow, findsOneWidget);
    await tester.ensureVisible(gameRow);
    await tester.tap(gameRow);
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Replay $_gameId'), findsOneWidget);
  });
}
