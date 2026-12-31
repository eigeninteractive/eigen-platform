import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eigen_flutter/shell_support.dart';

/// Styled countdown toward [deadline].
///
/// Shows remaining time as "12m 34s" or "45s". Turns [ColorScheme.error]
/// when under 60 seconds. Returns an empty widget once the deadline has
/// passed.
///
/// When the device is offline the countdown freezes at the last known value
/// and renders with a pause icon in [ColorScheme.onSurfaceVariant] so the
/// player knows the timer is not draining locally (though the server clock
/// continues).
///
/// Provide [style] to override the default [TextTheme.bodySmall], useful
/// when the countdown should be larger (e.g. inside the game screen).
///
/// [deadline] is an absolute server timestamp in epoch milliseconds, converted
/// here against the synchronized server clock; otherwise a device with a skewed
/// clock would show a countdown that disagrees with when the turn actually
/// expires.
///
/// Timing state is owned by [TurnTimerBuilder].
class TurnCountdown extends ConsumerWidget {
  const TurnCountdown({super.key, required this.deadline, this.style});

  /// Absolute server deadline, epoch milliseconds.
  final int deadline;

  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOffline = ref.watch(isOfflineProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return TurnTimerBuilder(
      deadline: ref.watch(serverClockProvider).deviceTimeFor(deadline),
      isPaused: isOffline,
      builder: (context, remaining) {
        if (remaining == Duration.zero) return const SizedBox.shrink();
        final isUrgent = !isOffline && remaining.inSeconds < 60;
        final seconds =
            (remaining.inMicroseconds / Duration.microsecondsPerSecond).ceil();
        final mm = seconds ~/ 60;
        final ss = seconds % 60;
        final label = mm > 0 ? '${mm}m ${ss}s' : '${ss}s';
        final color = isOffline
            ? colorScheme.onSurfaceVariant
            : isUrgent
            ? colorScheme.error
            : colorScheme.primary;
        final baseStyle = (style ?? Theme.of(context).textTheme.bodySmall)
            ?.copyWith(color: color, fontWeight: FontWeight.bold);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isOffline) ...[
              Icon(
                Icons.pause_rounded,
                size: 12,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 3),
            ],
            Text(label, style: baseStyle),
          ],
        );
      },
    );
  }
}
