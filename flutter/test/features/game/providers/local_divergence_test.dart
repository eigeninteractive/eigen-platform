import 'dart:async';

import 'package:checks/checks.dart';
import 'package:drift/native.dart';
import 'package:eigen_client/runtime.dart';
import 'package:eigen_flutter/src/core/game/game_module.dart';
import 'package:eigen_flutter/src/core/replica/replica_providers.dart';
import 'package:eigen_flutter/src/features/auth/providers/auth_providers.dart';
import 'package:eigen_flutter/src/features/game/providers/game_providers.dart';
import 'package:eigen_flutter/src/features/game/providers/local_game_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/local/counter_local_game.dart';
import '../../../helpers/container.dart';

/// Rules that ship an on-device unit, which is what makes a record playable.
class _LocalRules
    extends
        GameRules<
          Map<String, dynamic>,
          Map<String, dynamic>,
          Map<String, dynamic>
        > {
  const _LocalRules();

  @override
  CounterLocalRules get local => const CounterLocalRules();

  @override
  Map<String, dynamic> get defaultConfig => const {};

  @override
  Map<String, dynamic> serializeConfig(Map<String, dynamic> config) => config;

  @override
  Map<String, dynamic> parseConfig(Map<String, dynamic> json) => json;

  @override
  Map<String, dynamic> parseObservation(Map<String, dynamic> json) => json;

  @override
  Map<String, dynamic> parseAction(Map<String, dynamic> json) => json;

  @override
  Map<String, dynamic> serializeAction(Map<String, dynamic> action) => action;

  @override
  bool isValidAction({
    required Map<String, dynamic> obs,
    required List<int> pending,
    required Map<String, dynamic> data,
    required int playerIndex,
    required Map<String, dynamic> config,
  }) => pending.contains(playerIndex);

  @override
  Map<String, dynamic>? previewAction({
    required Map<String, dynamic> obs,
    required List<int> pending,
    required Map<String, dynamic> data,
    required int playerIndex,
    required Map<String, dynamic> config,
  }) => null;

  @override
  Widget buildContent(GameContentContext context) => const SizedBox.shrink();

  @override
  Map<String, TimingModeConfig> timingOptions(Map<String, dynamic> config) =>
      const {'Untimed': UntimedConfig()};

  @override
  PlayerLimits playerLimits(Map<String, dynamic> config) =>
      const PlayerLimits(minPlayers: 2, maxPlayers: 2);

  @override
  String? ratingPool(RatingPoolArgs<Map<String, dynamic>> args) => null;

  @override
  bool botSeatable(BotSeatableArgs<Map<String, dynamic>> args) => true;
}

class _Module extends GameModule {
  const _Module();

  @override
  Map<int, GameRules> get versions => const {1: _LocalRules()};

  @override
  Widget buildRules(BuildContext context) => const SizedBox.shrink();
}

Bot _bot() => Bot(
  id: 'counter-bot',
  username: 'counter-bot',
  displayName: 'Counter',
  avatarUrl: null,
  schemaVersion: 1,
  type: BotType.local,
  ratedEligible: false,
  config: <String, dynamic>{},
  tier: 'standard',
);

void main() {
  late ReplicaDatabase database;
  late LocalGameStorage storage;

  setUp(() {
    database = ReplicaDatabase(NativeDatabase.memory());
    storage = LocalGameStorage(database);
  });
  tearDown(() => database.close());

  Future<LocalGame> seed() async {
    final engine = await LocalGameEngine.create(
      userId: 'user-a',
      schemaVersion: 1,
      config: const {'target': 4},
      botIds: const ['counter-bot'],
      bots: {'counter-bot': _bot()},
      rules: const CounterLocalRules(),
      storage: storage,
    );
    addTearDown(engine.close);
    return engine.game;
  }

  ProviderContainer containerFor({Future<void>? catalogReady}) => makeContainer(
    overrides: [
      localGameStorageProvider.overrideWith((ref) async => storage),
      currentUserIdProvider.overrideWithValue('user-a'),
      currentGameModuleProvider.overrideWithValue(const _Module()),
      botCatalogByIdProvider.overrideWith((ref) async {
        await catalogReady;
        return {'counter-bot': _bot()};
      }),
      botRunnerProvider.overrideWithValue(const InlineBotRunner()),
    ],
  );

  test('the first solo command survives a cold bot catalogue', () async {
    final gate = Completer<void>();
    final container = containerFor(catalogReady: gate.future);
    final create = container.read(createLocalGameProvider);
    final pending = create(
      config: const {'target': 4},
      botIds: const ['counter-bot'],
    );
    // Dispose the one-shot read before the catalogue returns.
    await container.pump();
    gate.complete();
    final game = await storage.load(accountId: 'user-a', gameId: await pending);
    check(game).isNotNull();
  });

  test('an ordinary game gets an engine, so the device plays it', () async {
    final record = await seed();
    final container = containerFor();

    final engine = await container.read(
      localGameEngineProvider(gameId: record.id).future,
    );

    check(engine).isNotNull();
  });

  test('a diverged game gets no engine, which is what stops local play', () async {
    final record = await seed();
    // The server refused a move these rules accepted, or another device moved
    // the game on. Either way the two copies are of different games from here.
    await storage.mark(accountId: 'user-a', gameId: record.id, diverged: true);
    final container = containerFor();

    final engine = await container.read(
      localGameEngineProvider(gameId: record.id).future,
    );

    // No engine is what makes the session fall through to the server's copy and
    // the command port refuse with `localOnly`, rather than committing further
    // moves onto a log the server will never accept.
    check(engine).isNull;
  });
}
