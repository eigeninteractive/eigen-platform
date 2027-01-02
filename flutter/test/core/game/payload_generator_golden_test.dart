import 'dart:convert';
import 'dart:io';

import 'package:eigen_client/eigen_client.dart' show Frame, FrameTypeEnum;
import 'package:eigen_codegen/eigen_codegen.dart';
import 'package:eigen_flutter/eigen_flutter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/codegen/kitchen_sink_payloads.dart';
import '../../helpers/example_rules.dart';

class _SecondVersion extends Game2048ArenaV2RulesBase {
  late Game2048ArenaV2Context board;

  @override
  Widget buildContent(Game2048ArenaV2Context context) {
    board = context;
    return const SizedBox.shrink();
  }

  @override
  PlayerLimits playerLimits(Game2048ArenaV2Config config) =>
      const PlayerLimits(minPlayers: 2, maxPlayers: 2);

  @override
  Game2048ArenaV2Config get defaultConfig =>
      Game2048ArenaV2Config(boardSize: 4);

  @override
  bool isValidAction({
    required Game2048ArenaV2Observation obs,
    required List<int> pending,
    required Game2048ArenaV2Action data,
    required int playerIndex,
    required Game2048ArenaV2Config config,
  }) => data is Game2048ArenaV2ActionPass;
}

void main() {
  const contractPath = 'test/fixtures/codegen/kitchen_sink_contract.json';
  const payloadsPath = 'test/fixtures/codegen/kitchen_sink_payloads.dart';

  test('the broad generated payload fixture has no drift', () {
    final contract = jsonDecode(
      File(contractPath).readAsStringSync(),
    ) as Map<String, dynamic>;

    expect(
      generatePayloadLibrary(contract),
      File(payloadsPath).readAsStringSync(),
    );
  });

  test('generated v1 payloads decode and encode every supported shape', () {
    final wire = <String, dynamic>{
      'profile': <String, dynamic>{'display-name': 'Ada', 'nickname': null},
      'history': <dynamic>[
        <String, dynamic>{'display-name': 'Grace', 'nickname': 'Amazing Grace'},
      ],
      'matrix': <dynamic>[2, 4],
      'possible-moves': <dynamic>['class', null, r'cost$money'],
      r"quote'$key": r'literal$value',
    };

    final observation = Game2048ArenaV1Observation.fromJson(wire);

    expect(observation.profile.displayName, 'Ada');
    expect(observation.profile.nickname, isNull);
    expect(observation.history!.single.nickname, 'Amazing Grace');
    expect(observation.matrix, <int>[2, 4]);
    expect(observation.possibleMoves, <Game2048ArenaV1Move?>[
      Game2048ArenaV1Move.classValue,
      null,
      Game2048ArenaV1Move.costMoney,
    ]);
    expect(observation.note, isNull);
    expect(observation.quoteKey, r'literal$value');
    expect(observation.toJson(), wire);
    expect(Game2048ArenaV1Observation.fromJson(wire), observation);
    expect(
      Game2048ArenaV1Observation.fromJson(wire).hashCode,
      observation.hashCode,
    );
    expect(() => observation.matrix.add(8), throwsUnsupportedError);
    expect(() => observation.history!.clear(), throwsUnsupportedError);
  });

  test('generated nested actions and configs round-trip', () {
    final actionWire = <String, dynamic>{
      'move': 'in-progress',
      'targets': <dynamic>[1, 3],
      'metadata': <String, dynamic>{'switch': true},
    };
    final action = Game2048ArenaV1Action.fromJson(actionWire);

    expect(action.move, Game2048ArenaV1Move.inProgress);
    expect(action.metadata!.switchValue, isTrue);
    expect(action.toJson(), actionWire);
    expect(() => action.targets.add(5), throwsUnsupportedError);
    expect(
      () => Game2048ArenaV1Action.fromJson(<String, dynamic>{
        'move': 'in-progress',
        'targets': <dynamic>[1, 1],
      }),
      throwsFormatException,
    );
    expect(
      () => Game2048ArenaV1Action.fromJson(<String, dynamic>{
        'move': 'in-progress',
        'targets': <dynamic>[],
      }),
      throwsFormatException,
    );
    expect(
      () => Game2048ArenaV1Action.fromJson(<String, dynamic>{
        'move': 'in-progress',
        'targets': <dynamic>[1],
        'future-field': true,
      }),
      throwsFormatException,
    );

    final configWire = <String, dynamic>{
      'mode': 'team-play',
      'level': 2,
      'labels': <dynamic>['ranked', null],
    };
    final config = Game2048ArenaV1Config.fromJson(configWire);

    expect(config.mode, Game2048ArenaV1ConfigMode.teamPlay);
    expect(config.labels, <String?>['ranked', null]);
    expect(config.toJson(), configWire);
    expect(
      () => Game2048ArenaV1Config.fromJson(<String, dynamic>{
        ...configWire,
        'level': 3,
      }),
      throwsFormatException,
    );
    expect(() => config.labels.add('new'), throwsUnsupportedError);
  });

  test('version lookup keeps both frames, config and actions typed', () async {
    final v2 = _SecondVersion();
    final versions = <int, GameRules>{1: const ExampleRules(), 2: v2};
    final rules = versions[2]!;
    final config = rules.defaultConfig;
    expect(rules.serializeConfig(config), {'board-size': 4});
    final clock = ServerClock();
    GameFrame frame(int version) => rules.decodeFrame(
      Frame(
        type: FrameTypeEnum.frame,
        version: version,
        data: {'turn': version},
        pendingPlayers: const [0],
        canReact: false,
        deadline: null,
        playerTimes: null,
        turnStartedAt: null,
      ),
      clock,
    );
    Map<String, dynamic>? submitted;
    var invalid = 0;
    rules.render(
      config: config,
      frame: frame(7),
      previous: frame(6),
      gameStatus: GameStatus.active,
      outcomes: const [],
      playersContext: const PlayersContext(mySeat: Seated(0), players: {}),
      actionPending: false,
      onInvalidAction: () => invalid++,
      submit: (action) async {
        submitted = action;
        return ActionSubmitResult.committed;
      },
    );

    expect(v2.board.config.boardSize, 4);
    expect(v2.board.transition!.from.observation.turn, 6);
    expect(v2.board.frame.observation.turn, 7);
    final bid = Game2048ArenaV2Action.fromJson({
      'kind': 'bid',
      'suit': 'S',
      'amount': 2.03,
    });
    expect(v2.board.canSubmit(bid), isFalse);
    expect(invalid, 0);
    expect(await v2.board.onAction(bid), ActionSubmitResult.rejected);
    expect(invalid, 1);
    expect(submitted, isNull);
    expect(v2.board.canSubmit(Game2048ArenaV2ActionPass()), isTrue);
    await v2.board.onAction(Game2048ArenaV2ActionPass());
    expect(submitted, {'kind': 'pass'});
  });

  test('tagged actions round-trip and enforce variant constraints', () {
    final wire = {'kind': 'bid', 'suit': 'S', 'amount': 2.03};
    final bid = Game2048ArenaV2Action.fromJson(wire);
    expect(bid, isA<Game2048ArenaV2ActionBid>());
    expect(bid.toJson(), wire);
    for (final invalid in [
      {'kind': 'unknown'},
      {...wire, 'suit': 's'},
      {...wire, 'amount': 2.04},
      {...wire, 'kind': 'pass'},
    ]) {
      expect(
        () => Game2048ArenaV2Action.fromJson(invalid),
        throwsFormatException,
      );
    }
  });

  test('required nullable fields distinguish absence from explicit null', () {
    expect(
      () => Game2048ArenaV1Profile.fromJson(<String, dynamic>{
        'display-name': 'Ada',
      }),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains(
            'Game2048ArenaV1Profile.nickname: required field is missing',
          ),
        ),
      ),
    );
    expect(
      Game2048ArenaV1Profile.fromJson(<String, dynamic>{
        'display-name': 'Ada',
        'nickname': null,
      }).nickname,
      isNull,
    );
  });

  test('decode errors retain the nested collection path', () {
    expect(
      () => Game2048ArenaV1Observation.fromJson(<String, dynamic>{
        'profile': <String, dynamic>{'display-name': 'Ada', 'nickname': null},
        'matrix': <dynamic>[2, 'four'],
        'possible-moves': <dynamic>[],
        r"quote'$key": 'value',
      }),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('Game2048ArenaV1Observation.matrix[1]: expected an integer'),
        ),
      ),
    );
  });

  test('game payload enums remain strict within a schema version', () {
    expect(
      () => Game2048ArenaV1Move.fromJson('future-move'),
      throwsFormatException,
    );
  });
}
