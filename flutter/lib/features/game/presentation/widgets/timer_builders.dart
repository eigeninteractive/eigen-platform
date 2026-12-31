import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Headless widget that ticks toward a [deadline], exposing the remaining
/// [Duration] to a [builder] callback every second.
///
/// The timer self-cancels once the deadline passes. Use this as the
/// computation layer beneath any styled countdown widget.
///
/// [isPaused] freezes the displayed value until the clock resumes.
class TurnTimerBuilder extends StatefulWidget {
  const TurnTimerBuilder({
    super.key,
    required this.deadline,
    required this.builder,
    this.isPaused = false,
  });

  final DateTime deadline;
  final bool isPaused;

  /// Called every second with the remaining duration (clamped to zero).
  final Widget Function(BuildContext context, Duration remaining) builder;

  @override
  State<TurnTimerBuilder> createState() => _TurnTimerBuilderState();
}

class _TurnTimerBuilderState extends State<TurnTimerBuilder> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(TurnTimerBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPaused != oldWidget.isPaused ||
        widget.deadline != oldWidget.deadline) {
      if (widget.isPaused) {
        _timer?.cancel();
      } else {
        _sync();
      }
    }
  }

  // Align updates with the displayed second, including a short last tick.
  void _sync() {
    _timer?.cancel();
    final left = widget.deadline.difference(DateTime.now());
    _remaining = left.isNegative ? Duration.zero : left;
    if (widget.isPaused || _remaining == Duration.zero) return;
    final micros = _remaining.inMicroseconds % Duration.microsecondsPerSecond;
    final delay = micros == 0
        ? const Duration(seconds: 1)
        : Duration(milliseconds: (micros + 999) ~/ 1000);
    _timer = Timer(delay, () => setState(_sync));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _remaining);
}

/// Headless widget that computes a single player's remaining budget time,
/// exposing it to a [builder] callback every second.
///
/// The active player's bank drains live toward [deadline]; inactive players
/// receive their static [playerTimes] value. Use this as the computation layer
/// beneath any styled clock cell.
///
/// Pass the deadline for this seat, computed from its bank and start time.
///
/// Set [isPaused] to freeze the displayed value while offline.
class PlayerTimerBuilder extends StatelessWidget {
  const PlayerTimerBuilder({
    super.key,
    required this.playerTimes,
    required this.deadline,
    required this.pendingPlayers,
    required this.playerIndex,
    required this.builder,
    this.isPaused = false,
  });

  /// Remaining time in milliseconds per player, 0-indexed.
  final List<int> playerTimes;

  /// When the acting seat's bank runs out, on the device clock. Null in an
  /// untimed phase.
  final DateTime? deadline;

  /// Indices of currently active (draining) players.
  final List<int> pendingPlayers;

  /// The player whose time this widget tracks.
  final int playerIndex;

  final bool isPaused;

  /// Called every second with the computed remaining milliseconds and whether
  /// this player is currently active.
  final Widget Function(BuildContext context, int remainingMs, bool isActive)
  builder;

  @override
  Widget build(BuildContext context) {
    final base = playerTimes[playerIndex];
    final end = deadline;
    if (end == null || !pendingPlayers.contains(playerIndex)) {
      return builder(context, base, false);
    }
    return TurnTimerBuilder(
      deadline: end,
      isPaused: isPaused,
      builder: (context, remaining) =>
          builder(context, min(base, remaining.inMilliseconds), true),
    );
  }
}
