import 'package:eigen_client/src/api/server_clock.dart';

/// Timing data passed to [GameRules.buildContent] for every active game.
///
/// Fields are null when not applicable to the game's timing mode - check
/// before using. Use [TurnTimerBuilder] or [PlayerTimerBuilder] from
/// `timer_builders.dart` to render live countdowns from these values.
///
/// Index scheme: all lists are 0-based player indices, consistent with
/// [GameFrame.pendingPlayers].
class TimingContext {
  const TimingContext({
    required this.clock,
    this.playerTimes,
    this.turnStartedAt,
    this.deadline,
  });

  /// Server time. Deadlines are absolute server timestamps, so every countdown
  /// measures against this rather than the device clock - a device whose clock
  /// is off would otherwise disagree with when the turn actually expires.
  final ServerClock clock;

  /// Balances at [turnStartedAt] for running banks, final balances for
  /// responders. Null outside a bank decision.
  final List<int>? playerTimes;

  /// Common server epoch in milliseconds when these banks began draining.
  final int? turnStartedAt;

  /// Personal deadline for a running bank, otherwise the decision deadline.
  final int? deadline;

  /// Whether this decision has a deadline.
  bool get isTimed => deadline != null;

  /// The deadline on the device clock, for widgets that tick against
  /// `DateTime.now()`. Null when untimed.
  DateTime? get deviceDeadline {
    final at = deadline;
    return at == null ? null : clock.deviceTimeFor(at);
  }

  /// Time left on the current turn, or null when untimed.
  ///
  /// Clamped at zero once the deadline passes.
  Duration? get remaining {
    final at = deadline;
    return at == null ? null : clock.remainingUntil(at);
  }

  /// Live balance for a visible responder or the stored balance after answering.
  Duration? bankFor(int player, {required List<int> pendingPlayers}) {
    final times = playerTimes;
    if (times == null || player < 0 || player >= times.length) return null;
    final start = turnStartedAt;
    if (start != null && pendingPlayers.contains(player)) {
      final remaining = clock.remainingUntil(start + times[player]);
      if (remaining.inMilliseconds < times[player]) return remaining;
    }
    return Duration(milliseconds: times[player]);
  }
}
