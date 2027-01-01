/// Widget tests for the board.
///
/// Testing a game screen means building a [RpsV1Context] by hand; there
/// is no server, no socket and no auth involved, because `buildContent`
/// receives a plain value object. [_context] below is the whole harness, and
/// it is the piece worth copying into your own game.
///
/// Supply [MatchControls] for the standard layout and [AppConfig] for
/// [PlayerAvatar] to resolve relative URLs against the API host.
library;

import 'package:eigen_flutter/eigen_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rps_example/rps.dart';
import 'package:rps_example/src/v1/board.dart';

void main() {
  Widget board(RpsV1Context game) => MatchControls(
    onBack: () {},
    rulesBuilder: const RpsModule().buildRules,
    child: const RpsRulesV1().buildContent(game),
  );

  test('preferences tolerate missing, obsolete and invalid values', () {
    expect(RpsPreferences.fromJson({}).showHint, isTrue);
    expect(RpsPreferences.fromJson({'showHint': 42}).showHint, isTrue);
    final prefs = RpsPreferences.fromJson({'showHint': false, 'old': 0});
    expect(prefs.showHint, isFalse);
    expect(prefs.copyWith(showHint: true).toJson(), {'showHint': true});
  });

  test('eligibility follows the viewer and disables input during replay or submission', () async {
    RpsV1Context reaction({
      bool replay = false,
      bool busy = false,
      bool readOnly = false,
    }) => _context(
      observation: _fresh,
      pendingPlayers: const [1],
      canReact: true,
      isReplay: replay,
      actionPending: busy,
      readOnly: readOnly,
    );
    expect(reaction().canAct, isTrue);
    expect(reaction(replay: true).canAct, isFalse);
    expect(reaction(busy: true).canAct, isFalse);
    expect(reaction(readOnly: true).canAct, isFalse);
    expect(reaction(readOnly: true).actionPending, isFalse);
    final action = RpsV1Action(move: RpsV1Move.paper);
    expect(await reaction().onAction(action), ActionSubmitResult.committed);
    for (final blocked in [reaction(replay: true), reaction(busy: true)]) {
      expect(await blocked.onAction(action), ActionSubmitResult.rejected);
    }
    expect(
      _context(observation: _fresh, pendingPlayers: const [1]).canAct,
      isFalse,
    );
  });

  testWidgets('offers a throw when the seat is pending', (tester) async {
    await tester.pumpWidget(
      _harness(board(_context(observation: _fresh, pendingPlayers: const [0]))),
    );

    expect(find.text('Your throw.'), findsOneWidget);
    expect(_enabledMoves(tester), 3);
  });

  testWidgets('locks the board the moment a throw is tapped', (tester) async {
    RpsV1Action? submitted;
    await tester.pumpWidget(
      _harness(
        board(
          _context(
            observation: _fresh,
            pendingPlayers: const [0],
            onAction: (action) async {
              submitted = action;
              return ActionSubmitResult.committed;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.bySemanticsLabel('paper'));
    await tester.pump();

    // The tap is reflected before any frame comes back: the optimism this
    // game has, standing in for a `previewAction` it cannot implement.
    expect(submitted?.move, RpsV1Move.paper);
    expect(find.text('Waiting for your opponent…'), findsOneWidget);
    expect(_enabledMoves(tester), 0);
  });

  testWidgets('re-enables the board when a throw does not commit', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(
        board(
          _context(
            observation: _fresh,
            pendingPlayers: const [0],
            onAction: (_) async => ActionSubmitResult.rejected,
          ),
        ),
      ),
    );

    await tester.tap(find.bySemanticsLabel('rock'));
    await tester.pump();

    // No frame is coming for a rejected submit, so the guess has to be undone
    // here or the player would be locked out for the rest of the round.
    expect(_enabledMoves(tester), 3);
  });

  testWidgets('will not offer a second throw in the same round', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(
        board(
          _context(
            observation: RpsV1Observation.fromJson(const {
              'round': 1,
              'wins': [0, 0],
              'lastRound': null,
              'yourMove': 'rock',
            }),
            pendingPlayers: const [0],
          ),
        ),
      ),
    );

    expect(_enabledMoves(tester), 0);
    expect(find.text('Waiting for your opponent…'), findsOneWidget);
  });

  testWidgets('renders the reveal and the score after a round', (tester) async {
    await tester.binding.setSurfaceSize(const Size(640, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _harness(
        board(
          _context(
            observation: RpsV1Observation.fromJson(const {
              'round': 2,
              'wins': [1, 0],
              'lastRound': {
                'moves': ['rock', 'scissors'],
                'winner': 0,
              },
              'yourMove': null,
            }),
            pendingPlayers: const [0],
          ),
        ),
      ),
    );

    expect(find.text('Round 2 · first to 3'), findsOneWidget);
    await tester.ensureVisible(find.text('You won the round'));
    expect(find.text('You won the round'), findsOneWidget);
  });

  testWidgets('reports the match result once it is finished', (tester) async {
    await tester.pumpWidget(
      _harness(
        board(
          _context(
            observation: _fresh,
            pendingPlayers: const [],
            gameStatus: GameStatus.finished,
            outcomes: [
              Outcome(
                playerIndex: 0,
                result: OutcomeResultEnum.loss,
                placement: 2,
                teamIndex: 0,
                score: null,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('You lost the match.'), findsOneWidget);
    expect(_enabledMoves(tester), 0);
  });
}

final _fresh = RpsV1Observation.fromJson(const {
  'round': 1,
  'wins': [0, 0],
  'lastRound': null,
  'yourMove': null,
});

/// A [RpsV1Context] for seat 0 of a two-player match.
RpsV1Context _context({
  required RpsV1Observation observation,
  required List<int> pendingPlayers,
  bool canReact = false,
  bool isReplay = false,
  bool readOnly = false,
  bool actionPending = false,
  GameStatus gameStatus = GameStatus.active,
  List<Outcome> outcomes = const [],
  GameTransition<RpsV1Observation>? transition,
  Future<ActionSubmitResult> Function(RpsV1Action)? onAction,
}) {
  return RpsV1Context(
    config: RpsV1Config(targetWins: 3),
    frame: GameFrame(
      observation: observation,
      pendingPlayers: pendingPlayers,
      canReact: canReact,
      version: 1,
      timing: TimingContext(clock: ServerClock()),
    ),
    transition: transition,
    gameStatus: gameStatus,
    outcomes: outcomes,
    readOnly: readOnly,
    actionPending: actionPending,
    isReplay: isReplay,
    onAction: onAction ?? (_) async => ActionSubmitResult.committed,
    onInvalidAction: () {},
    playersContext: PlayersContext(
      mySeat: const Seated(0),
      players: {0: _player(0, 'You'), 1: _player(1, 'Opponent')},
    ),
  );
}

GamePlayer _player(int index, String name) => GamePlayer(
  playerIndex: index,
  type: SeatTypeEnum.human,
  info: Player(
    id: 'player-$index',
    username: name.toLowerCase(),
    displayName: name,
    avatarUrl: null,
    isAnonymous: false,
  ),
);

Widget _harness(Widget content) => ProviderScope(
  overrides: [
    appConfigProvider.overrideWithValue(
      const AppConfig(
        branding: Branding(appName: 'RPS', seedColor: Colors.teal),
        engine: EngineConfig(apiBaseUrl: 'https://example.invalid'),
      ),
    ),
  ],
  child: MaterialApp(home: Scaffold(body: content)),
);

/// How many of the three move buttons are currently tappable.
int _enabledMoves(WidgetTester tester) => tester
    .widgetList<IconButton>(
      find.descendant(
        of: find.byType(RpsBoard),
        matching: find.byType(IconButton),
      ),
    )
    .where((button) => button.onPressed != null)
    .length;
