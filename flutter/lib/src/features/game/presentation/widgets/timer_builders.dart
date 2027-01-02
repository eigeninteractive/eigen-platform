import 'dart:async';
import 'dart:math';

import 'package:eigen_client/eigen_client.dart';
import 'package:flutter/widgets.dart';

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
      if (widget.isPaused && widget.deadline == oldWidget.deadline) {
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

/// Ticks one visible seat's time bank, using the frame's synchronized clock.
/// Inactive banks stay fixed. Untimed and replay frames show nothing.
class PlayerTimerBuilder extends StatelessWidget {
  const PlayerTimerBuilder({
    super.key,
    required this.frame,
    required this.playerIndex,
    required this.builder,
    this.isPaused = false,
  });

  final GameFrame<Object?> frame;
  final int playerIndex;

  /// Freeze the display when inspecting an offline copy of a live match.
  final bool isPaused;

  /// Only the clock cell rebuilds as this seat's time changes.
  final Widget Function(BuildContext context, Duration remaining, bool running)
  builder;

  @override
  Widget build(BuildContext context) {
    final timing = frame.timing;
    final times = timing.playerTimes;
    if (times == null || playerIndex < 0 || playerIndex >= times.length) {
      return const SizedBox.shrink();
    }
    final bank = times[playerIndex];
    final start = timing.turnStartedAt;
    if (start == null || !frame.pendingPlayers.contains(playerIndex)) {
      return builder(context, Duration(milliseconds: bank), false);
    }
    return TurnTimerBuilder(
      deadline: timing.clock.deviceTimeFor(start + bank),
      isPaused: isPaused,
      builder: (context, remaining) => builder(
        context,
        Duration(milliseconds: min(bank, remaining.inMilliseconds)),
        !isPaused && remaining > Duration.zero,
      ),
    );
  }
}
