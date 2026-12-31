import 'dart:async';

import 'package:eigen_flutter/core/analytics/analytics_provider.dart';
import 'package:eigen_flutter/core/api/engine_api_providers.dart';
import 'package:eigen_flutter/core/api/retry_policy.dart';
import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/core/game/game_module.dart';
import 'package:eigen_flutter/core/replica/replica_providers.dart';
import 'package:eigen_flutter/features/auth/providers/auth_providers.dart';
import 'package:eigen_flutter/features/game/providers/local_game_providers.dart';
import 'package:eigen_flutter/features/game/utils/bot_compatibility.dart';
import 'package:eigen_flutter/shared/providers/player_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'game_providers.g.dart';

/// Provider for GameRepository instance.
@Riverpod(keepAlive: true)
GameRepository gameRepository(Ref ref) {
  return ref.watch(engineClientProvider).games;
}

/// The active [GameModule].
///
/// `EigenFlutterScope` registers the game module for normal apps. Widget tests that
/// construct their own `ProviderScope` can override it directly:
/// ```dart
/// currentGameModuleProvider.overrideWithValue(const TicTacToeModule())
/// ```
/// Throws [UnimplementedError] at startup if no override is provided.
@Riverpod(keepAlive: true)
GameModule currentGameModule(Ref ref) => throw UnimplementedError(
  'No GameModule registered. '
  'Add currentGameModuleProvider.overrideWithValue(...) to ProviderScope.',
);

/// The bot catalog for this deployment - the pickers' source of truth.
///
/// Read from the replica, which the sync pass keeps current, so a picker opens
/// with no request and an offline device can still name the opponents of a game
/// it is already playing. The catalog is deployment-global public reference
/// data, shared by every account on the device.
@Riverpod(keepAlive: true)
Stream<List<Bot>> availableBots(Ref ref) async* {
  final public = await ref.watch(publicReplicaProvider.future);
  yield* public.watchBots();
}

/// The bot catalog indexed by id, for O(1) capability lookups.
@Riverpod(keepAlive: true)
Future<Map<String, Bot>> botCatalogById(Ref ref) async {
  final bots = await ref.watch(availableBotsProvider.future);
  return {for (final bot in bots) bot.id: bot};
}

/// Whether the solo-play entry should be offered for this deployment.
///
/// Solo play has two arms, and either one is enough to open the picker:
///
/// 1. **Server-seated.** A bot this build's rules can play, in a *timed* mode.
///    Dispatch is single-attempt, so if a bot's turn is never delivered the only
///    thing that resolves the game is the turn deadline firing the server's
///    alarm. Untimed would mean no deadline, no alarm, and a game wedged
///    forever, which is why the server refuses it on the seating path.
/// 2. **On the device.** An untimed mode whose bots this build runs itself. No
///    dispatch can fail here, so no deadline is needed, which is exactly why the
///    two arms partition by timing. See [localPlayAvailable].
///
/// Both conditions are enforced server-side as well; this only avoids offering
/// an entry that would open a dead-end picker.
///
/// Guests are deliberately *not* gated out: solo-vs-bot is a guest's first-run
/// experience, and the server accepts it - the game simply comes out unrated,
/// since rating requires a registered account.
@riverpod
bool soloPlayAvailable(Ref ref) {
  final module = ref.watch(currentGameModuleProvider);
  final bots = ref.watch(availableBotsProvider).value ?? const [];

  final hasTimedMode = module
      .timingForConfig(module.defaultConfig)
      .values
      .any((config) => config is! UntimedConfig);
  final hasServerBot = bots.any(
    (bot) => bot.supportsGameSchema(module.latestSchemaVersion),
  );
  return (hasTimedMode && hasServerBot) ||
      ref.watch(localPlayAvailableProvider);
}

/// The caller's games still in play, "your turn" first then most recently
/// changed.
///
/// Read from the replica (decision 0013): online and local games are rows in
/// the same table, so nothing merges them, and opening the list costs no
/// request. It re-emits when a writer changes a row it shows: a sync pass, a
/// live session, or the local engine.
@riverpod
Stream<List<GameSummary>> activeGames(Ref ref) async* {
  final replica = await ref.watch(accountReplicaProvider.future);
  if (replica == null) {
    yield const [];
    return;
  }
  yield* replica.watchActiveGames();
}

/// The caller's ended games, most recently ended first, up to [limit].
///
/// History grows by raising [limit]. When the replica runs out before the limit
/// and older history remains on the server, the history screen asks the sync
/// coordinator for the next page, and this re-emits as it lands.
@riverpod
Stream<List<GameSummary>> finishedGames(Ref ref, {required int limit}) async* {
  final replica = await ref.watch(accountReplicaProvider.future);
  if (replica == null) {
    yield const [];
    return;
  }
  yield* replica.watchFinishedGames(limit: limit);
}

/// One game's live session: the single subscription a game screen needs.
///
/// Every emission is a COMPLETE session, which is what makes `.value` on this
/// sound. The old shape streamed heterogeneous events and had each derived
/// provider type-test the newest one, so a frame arriving after a roster
/// snapshot silently reverted the roster, and nothing on the socket reported a
/// status change at all.
///
/// One socket owns connection recovery. Riverpod must not restart it when the
/// socket reports a failure: that would reset its backoff and retry permanent
/// refusals. Failures opening prerequisite storage retain the normal policy.
@Riverpod(retry: gameSessionRetry)
Stream<GameSession> gameSession(Ref ref, {required String gameId}) async* {
  // Where the game is played is a property of the game, resolved once. A local
  // game's engine states the same complete snapshots the socket does, so
  // everything downstream of here - the frame, the transition, the roster, the
  // outcomes - is identical either way and no screen branches.
  final engine = await ref.watch(
    localGameEngineProvider(gameId: gameId).future,
  );
  if (engine != null) {
    yield* localGameSessions(engine);
    return;
  }
  final games = ref.watch(gameRepositoryProvider);
  final replica = await ref.watch(accountReplicaProvider.future);
  if (replica == null) {
    yield* games.sessions(gameId);
    return;
  }
  // Opens from the replica straight away, then the live session takes over and
  // is stored as it passes (decision 0013).
  yield* replicatedSessions(replica: replica, games: games, gameId: gameId);
}

/// Leaves live-feed recovery with the socket; retries prerequisite reads only.
Duration? gameSessionRetry(int retryCount, Object error) =>
    error is GameConnectionException
    ? null
    : engineProviderRetry(retryCount, error);

/// The game's status, live.
///
/// A selector, not a fetch. Every screen decision that used to read a summary
/// that nothing refetched reads this instead.
@riverpod
GameStatus? gameStatus(Ref ref, {required String gameId}) =>
    ref.watch(gameSessionProvider(gameId: gameId)).value?.status;

/// The seats, live: the roster the server stated with the newest snapshot.
@riverpod
List<Seat> gameSeats(Ref ref, {required String gameId}) =>
    ref.watch(gameSessionProvider(gameId: gameId)).value?.snapshot.players ??
    const [];

/// Whether the current wire payload contains gameplay semantics this build
/// cannot safely interpret.
typedef GameWireCompatibility = ({
  bool unknownStatus,
  bool unknownSeatType,
  bool unknownFrameType,
  bool unknownAccess,
});

extension GameWireCompatibilityX on GameWireCompatibility {
  /// Whether gameplay must stop until the client updates.
  bool get requiresUpdate =>
      unknownStatus || unknownSeatType || unknownFrameType;
}

/// Compatibility verdict over the live session.
///
/// Status, seat type, and frame type drive gameplay behavior, so guessing would
/// be unsafe. Metadata-only unknowns such as access remain usable with
/// conservative UI. One source now, so there is no second copy of the same field
/// to check.
@riverpod
GameWireCompatibility gameWireCompatibility(Ref ref, {required String gameId}) {
  final session = ref.watch(gameSessionProvider(gameId: gameId)).value;
  return evaluateGameWireCompatibility(
    status: session?.status,
    seats: session?.snapshot.players,
    access: session?.snapshot.access,
    frameType: session?.frame?.type,
  );
}

/// Computes compatibility without requiring a provider container.
GameWireCompatibility evaluateGameWireCompatibility({
  GameStatus? status,
  Iterable<Seat>? seats,
  GameAccess? access,
  FrameTypeEnum? frameType,
}) {
  return (
    unknownStatus: status == GameStatus.unknownDefaultOpenApi,
    unknownSeatType: _hasUnknownSeatType(seats),
    unknownFrameType: frameType == FrameTypeEnum.unknownDefaultOpenApi,
    unknownAccess: access == GameAccess.unknownDefaultOpenApi,
  );
}

bool _hasUnknownSeatType(Iterable<Seat>? seats) =>
    seats?.any((seat) => seat.type == SeatTypeEnum.unknownDefaultOpenApi) ??
    false;

/// The game's seats with their identities resolved, plus which one is mine.
///
/// Seats come from the live session, so this re-derives as players join and
/// leave. Identities come from the replica: humans from its players, bots from
/// its catalog.
@riverpod
Future<PlayersContext> gamePlayers(Ref ref, {required String gameId}) async {
  final seats = ref.watch(gameSeatsProvider(gameId: gameId));
  final currentUserId = ref.watch(currentUserIdProvider);

  final entries = await Future.wait([
    for (final seat in seats) _resolveSeat(ref, gameId: gameId, seat: seat),
  ]);

  final mySeat = seats
      .where((p) => p.userId == currentUserId)
      .map((p) => p.playerIndex)
      .firstOrNull;

  return PlayersContext(
    players: Map.fromEntries(entries),
    mySeat: mySeat == null ? const Viewer() : Seated(mySeat),
  );
}

/// Resolves one seat's identity, substituting a placeholder for a purged
/// account.
///
/// A human's identity comes from the replica, fetched once when it holds none;
/// a bot's comes from the catalog. Both ids are null when a human deleted their
/// account after the game finished, and a human id the server no longer knows
/// is the same deletion seen later. The seat still has to render, so it gets a
/// synthetic identity - marked [GamePlayer.isDeleted] so callers know not to
/// feed its id back into an identity lookup or a profile sheet.
Future<MapEntry<int, GamePlayer>> _resolveSeat(
  Ref ref, {
  required String gameId,
  required Seat seat,
}) async {
  final Player? info;
  if (seat.userId case final userId?) {
    info = await ref.watch(playerIdentityProvider(id: userId).future);
  } else if (seat.botId case final botId?) {
    final bot = (await ref.watch(botCatalogByIdProvider.future))[botId];
    info = bot == null ? null : playerOfBot(bot);
  } else {
    info = null;
  }
  return MapEntry(
    seat.playerIndex,
    GamePlayer(
      playerIndex: seat.playerIndex,
      type: seat.type,
      info: info ?? _deletedPlayer(gameId, seat.playerIndex),
      isDeleted: info == null,
    ),
  );
}

/// Synthetic identity for a seat whose account has been deleted.
///
/// The id and username are seat-scoped so two deleted players in one game
/// render distinctly, and so neither collides with a real id.
Player _deletedPlayer(String gameId, int playerIndex) => Player(
  id: 'deleted_${gameId}_$playerIndex',
  username: 'player_$playerIndex',
  displayName: 'Deleted User',
  avatarUrl: null,
  isAnonymous: false,
);

/// Joins a game by invite code, answering with the seated session.
///
/// The session carries the game's id, which is the only place a by-code caller
/// learns it. Auto-disposes once the join screen navigates away. The screen uses
/// [ref.listen] to react to the result rather than watching the value directly,
/// so navigation happens exactly once.
@riverpod
Future<Session> joinByCode(Ref ref, {required String code}) => ref
    .read(gameRepositoryProvider)
    .joinGameByCode(
      code,
      clientSchemaVersion: ref
          .read(currentGameModuleProvider)
          .latestSchemaVersion,
    );

/// A finished game's outcomes.
///
/// A projection of the live session rather than a fetch: they ride the finishing
/// frame, and a cold open of a finished game gets them on whatever its newest
/// frame is. Empty while the game is still running.
@riverpod
List<Outcome> gameOutcomes(Ref ref, {required String gameId}) {
  final session = ref.watch(gameSessionProvider(gameId: gameId)).value;
  final outcomes = session?.frame?.outcomes ?? const [];
  if (outcomes.any(
    (outcome) => outcome.result == OutcomeResultEnum.unknownDefaultOpenApi,
  )) {
    unawaited(
      ref
          .read(analyticsServiceProvider)
          .wireEnumFallback(enumType: 'OutcomeResult', surface: 'game'),
    );
  }
  return outcomes;
}

/// A player's most recent finished public games, for the replay list on their
/// profile.
///
/// Works for any player, human or bot. Public and finished only, so it never
/// exposes a game that was not already replayable by anyone holding its id.
@riverpod
Future<List<GameSummary>> playerPublicFinishedGames(
  Ref ref, {
  required String playerId,
}) async {
  final page = await ref.watch(gameRepositoryProvider).getPlayerGames(playerId);
  return page.games;
}
