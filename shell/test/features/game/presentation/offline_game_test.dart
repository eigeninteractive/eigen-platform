import 'dart:async';

import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/features/game/presentation/screens/game_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/replica.dart';

/// What being offline means on a game screen (decision 0013): a game played on
/// the server is the replica's copy, shown and not played; a game played on
/// this device is unaffected, because nothing about it needs a network.

const _gameId = '11111111-2222-3333-4444-555555555555';
const _me = 'user-a';
const _offlineLabel = 'Offline · showing this game as it was last seen';

Session _session({required String origin, int version = 2}) =>
    Session.fromJson({
      'type': 'session',
      'seq': version + 1,
      'gameId': _gameId,
      'shortCode': origin == 'local' ? '' : 'ABC123',
      'access': origin == 'local' ? 'private' : 'public',
      'origin': origin,
      'schemaVersion': 1,
      'config': <String, dynamic>{},
      'turnSeconds': null,
      'budgetSeconds': null,
      'incrementSeconds': null,
      'rated': false,
      'ratingPool': null,
      'minPlayers': 2,
      'maxPlayers': 2,
      'createdBy': _me,
      'status': 'active',
      'players': <Map<String, dynamic>>[
        {'playerIndex': 0, 'userId': _me, 'botId': null, 'type': 'human'},
        {'playerIndex': 1, 'userId': null, 'botId': 'bot-1', 'type': 'bot'},
      ],
      'version': version,
      'frame': {
        'type': 'frame',
        'version': version,
        'data': <String, dynamic>{
          'board': <int?>[null],
        },
        'pendingPlayers': <int>[0],
        'deadline': null,
        'playerTimes': null,
        'turnStartedAt': null,
        'canReact': false,
      },
    });

Future<void> _pump(
  WidgetTester tester, {
  required bool decidedHere,
  required bool offline,
  Stream<GameSession>? sessions,
  _Board? board,
  _Commands? commands,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...withoutReplica(),
        if (board != null)
          gamePlayersProvider(gameId: _gameId).overrideWith(
            (ref) async => const PlayersContext(players: {}, mySeat: Seated(0)),
          ),
        if (board != null)
          gameRulesProvider(gameId: _gameId).overrideWith((ref) async => board),
        if (commands != null)
          gameCommandsProvider(gameId: _gameId)
              .overrideWith((ref) async => commands),
        currentGameModuleProvider.overrideWithValue(const SampleModule()),
        appConfigProvider.overrideWithValue(
          const AppConfig(
            branding: Branding(appName: 'Test'),
            engine: EngineConfig(apiBaseUrl: 'https://example.test'),
          ),
        ),
        currentUserProvider.overrideWithValue(
          const AuthUser(id: _me, isAnonymous: false),
        ),
        currentUserIdProvider.overrideWithValue(_me),
        isOfflineProvider.overrideWithValue(offline),
        // The bot seat's name is not what these assert.
        availableBotsProvider.overrideWith((ref) => Stream.value(const [])),
        isLocalGameProvider(gameId: _gameId)
            .overrideWith((ref) async => decidedHere),
        gameSessionProvider(gameId: _gameId).overrideWith(
          (ref) =>
              sessions ??
              Stream.value(
                GameSession(
                  snapshot: _session(origin: decidedHere ? 'local' : 'online'),
                  frame: null,
                ),
              ),
        ),
      ],
      child: const MaterialApp(home: GameScreen(gameId: _gameId)),
    ),
  );
  await tester.pump();
  await tester.pump();
}

class _Board extends SampleRules {
  late GameContentContext current;

  @override
  Widget buildContent(GameContentContext context) {
    current = context;
    return const MatchScaffold(child: SizedBox.expand());
  }
}

class _Commands implements GameCommands {
  final response = Completer<CommandAccepted>();

  @override
  Future<CommandAccepted> submitAction({
    required int seat,
    required Map<String, dynamic> data,
    required int expectedVersion,
  }) => response.future;

  @override
  Future<CommandAccepted> forfeit({required int seat}) =>
      throw UnimplementedError();
}

void main() {
  testWidgets(
    'the match menu confirms resignation and keeps board gestures local',
    (tester) async {
      final session = _session(origin: 'online');
      await _pump(
        tester,
        decidedHere: false,
        offline: false,
        sessions: Stream.value(
          GameSession(snapshot: session, frame: session.frame),
        ),
        board: _Board(),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RefreshIndicator), findsNothing);
      expect(find.text('Forfeit…'), findsNothing);
      await tester.tap(find.byTooltip('Match menu'));
      await tester.pumpAndSettle();
      expect(find.text('Gameplay settings'), findsNothing);
      await tester.tap(find.text('Forfeit…'));
      await tester.pumpAndSettle();
      expect(find.text('Forfeit game?'), findsOneWidget);
      await tester.tap(find.text('Keep playing'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(MatchScaffold), findsOneWidget);
    },
  );

  testWidgets('a concurrent answer cannot release the submit lock', (
    tester,
  ) async {
    final sessions = StreamController<GameSession>();
    addTearDown(sessions.close);
    final commands = _Commands();
    final board = _Board();
    Future<void> emit(int version) async {
      final session = _session(origin: 'online', version: version);
      sessions.add(GameSession(snapshot: session, frame: session.frame));
      await tester.pump();
      await tester.pump();
      await tester.pump();
    }

    await _pump(
      tester,
      decidedHere: false,
      offline: false,
      sessions: sessions.stream,
      board: board,
      commands: commands,
    );
    await emit(2);
    expect(board.current.canAct, isTrue);
    final result = board.current.onAction(const SampleAction(0));
    await emit(3);
    expect(board.current.canAct, isFalse);
    commands.response.complete(
      CommandAccepted(session: _session(origin: 'online', version: 4)),
    );
    await tester.pump();
    expect(await result, ActionSubmitResult.committed);
    expect(board.current.canAct, isFalse);
    await emit(4);
    expect(board.current.canAct, isTrue);
  });

  testWidgets('a server game offline says the board is where it was left', (
    tester,
  ) async {
    await _pump(tester, decidedHere: false, offline: true);

    expect(find.text(_offlineLabel), findsOneWidget);
  });

  testWidgets('a server game online shows no such banner', (tester) async {
    await _pump(tester, decidedHere: false, offline: false);

    expect(find.text(_offlineLabel), findsNothing);
  });

  testWidgets('a game this device decides is not waiting for a network', (
    tester,
  ) async {
    await _pump(tester, decidedHere: true, offline: true);

    // Neither banner: it is not offline in any sense that matters here, and
    // there is nothing to reconnect to.
    expect(find.text(_offlineLabel), findsNothing);
    expect(find.text('Reconnecting…'), findsNothing);
  });
}
