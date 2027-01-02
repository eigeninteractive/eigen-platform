import 'package:eigen_flutter/src/core/api/engine_api_providers.dart';
import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/src/core/game/game_module.dart';
import 'package:eigen_flutter/src/features/game/providers/game_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'game_frame_provider.g.dart';

/// The [GameRules] version unit for a specific game, resolved once from the
/// game's immutable schema version.
///
/// This is the single version-dispatch point on the client: everything
/// downstream (engine, content, bots, seatability) consumes the resolved unit
/// and never branches on version.
@riverpod
Future<GameRules> gameRules(Ref ref, {required String gameId}) async {
  final session = await ref.watch(gameSessionProvider(gameId: gameId).future);
  final module = ref.watch(currentGameModuleProvider);
  final rules = module.versions[session.snapshot.schemaVersion];
  if (rules == null) {
    // Created by a newer build (or a retired version) - refuse rather than
    // mis-parse with the wrong generation of code.
    throw UnsupportedGameSchemaException(
      gameSchema: session.snapshot.schemaVersion,
      supportedSchema: module.latestSchemaVersion,
    );
  }
  return rules;
}

/// The parsed game config, produced once from the immutable config payload.
///
/// The resolved rules unit restores its concrete type when rendering.
@riverpod
Future<Object> gameConfig(Ref ref, {required String gameId}) async {
  final rules = await ref.watch(gameRulesProvider(gameId: gameId).future);
  final session = await ref.watch(gameSessionProvider(gameId: gameId).future);
  return rules.parseConfig(session.snapshot.config as Map<String, dynamic>)
      as Object;
}

/// Decode each version's current and previous frames once for rendering.
@riverpod
GameFrame? gameFrame(Ref ref, {required String gameId, bool previous = false}) {
  final session = ref.watch(gameSessionProvider(gameId: gameId)).value;
  final rules = ref.watch(gameRulesProvider(gameId: gameId)).value;
  final frame = previous ? session?.previousFrame : session?.frame;
  if (rules == null || frame == null) return null;
  return rules.decodeFrame(frame, ref.watch(serverClockProvider));
}
