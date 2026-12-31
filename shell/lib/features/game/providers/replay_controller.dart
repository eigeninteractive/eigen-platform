import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_client/eigen_client.dart';

part 'replay_controller.g.dart';

/// The full ordered frame history of a finished game.
///
/// Read from the replica when it holds all of it, which it always does for a
/// game played on this device and does for an online game opened before (up to
/// the replica's replay budget), so a replay opens offline. Otherwise fetched
/// once and stored, since a finished game's history never changes.
///
/// A participant receives their own seat's projection; a non-participant
/// replaying a public game receives the observer projection - the shape is
/// identical either way, so the replay UI does not branch on it. The same range
/// endpoint backs live gap recovery; replay is just the whole range rather than
/// a missing slice of it.
@riverpod
Future<List<Frame>> replayFrames(Ref ref, {required String gameId}) async {
  final replica = await ref.watch(accountReplicaProvider.future);
  final held = await replica?.replayFrames(gameId);
  if (held != null) return held;
  final frames = await ref
      .watch(gameRepositoryProvider)
      .getFrames(gameId, replay: true);
  await replica?.applyReplay(gameId, frames);
  return frames;
}

/// The current position within a game's replay, as an index into
/// [replayFramesProvider].
///
/// Starts at 0 (the initial frame) so the replay plays forward from the
/// beginning. `frameCount` is passed by the screen once the frames have
/// loaded, so stepping and scrubbing clamp to the valid range without the
/// controller re-reading the async list. Stepping forward one frame keeps the
/// underlying `version` consecutive, which is what lets the game animate the
/// transition; jumping or stepping back is non-consecutive and snaps.
@riverpod
class ReplayCursor extends _$ReplayCursor {
  @override
  int build({required String gameId, required int frameCount}) => 0;

  int? _previous;

  /// Only a forward step has a predecessor to animate from.
  int? get previousIndex => _previous;

  /// Advances to the next frame, if any. A single forward step animates.
  void next() {
    if (state >= frameCount - 1) return;
    _previous = state;
    state++;
  }

  /// Returns to the previous frame, if any. Snaps (non-consecutive version).
  void previous() {
    jumpTo(state - 1);
  }

  /// Jumps to an arbitrary frame (e.g. a scrubber drag), clamped to range.
  void jumpTo(int index) {
    if (frameCount == 0) return;
    _previous = null;
    state = index.clamp(0, frameCount - 1);
  }
}

/// The [GameFrame] for a single replay frame index.
///
/// Memoized per `(gameId, index)`: [GameRules.parseObservation] runs once per
/// frame no matter how often the user steps back and forth across it. Timing is
/// always empty, since a replay has no live clocks. Returns null until the frames
/// and the version unit have both loaded, or for an out-of-range index.
@riverpod
GameFrame? replayFrameAt(
  Ref ref, {
  required String gameId,
  required int index,
}) {
  final rules = ref.watch(gameRulesProvider(gameId: gameId)).value;
  final frames = ref.watch(replayFramesProvider(gameId: gameId)).value;
  if (rules == null || frames == null || index < 0 || index >= frames.length) {
    return null;
  }
  final frame = frames[index];
  return rules.decodeFrame(frame, ref.watch(serverClockProvider), replay: true);
}
