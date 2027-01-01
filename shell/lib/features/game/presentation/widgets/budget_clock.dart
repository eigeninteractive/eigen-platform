import 'package:eigen_client/eigen_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eigen_flutter/shell_support.dart';

/// Independently ticking player banks with a warning near the deadline.
class BudgetClock extends ConsumerWidget {
  const BudgetClock({
    super.key,
    required this.frame,
    required this.myPlayerIndex,
  });

  final GameFrame<Object?> frame;

  /// This client's player index; their cell is labelled "You".
  final int myPlayerIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOffline = ref.watch(isOfflineProvider);
    final colorScheme = Theme.of(context).colorScheme;

    final playerTimes = frame.timing.playerTimes!;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          for (int i = 0; i < playerTimes.length; i++)
            PlayerTimerBuilder(
              frame: frame,
              playerIndex: i,
              isPaused: isOffline,
              builder: (context, remaining, isActive) {
                final remainingMs = remaining.inMilliseconds;
                final isMine = i == myPlayerIndex;
                // Final-headroom zone for my own active cell: capped to a
                // fraction of the bank so a tiny bank doesn't sit permanently
                // in the cue.
                final softMarginMs = softDeadlineMarginFor(
                  Duration(milliseconds: playerTimes[i]),
                ).inMilliseconds;
                return _ClockCell(
                  remainingMs: remainingMs,
                  label: isMine ? 'You' : 'P${i + 1}',
                  isActive: isActive,
                  isSubmitZone:
                      isMine && isActive && remainingMs <= softMarginMs,
                  colorScheme: colorScheme,
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ClockCell extends StatelessWidget {
  const _ClockCell({
    required this.remainingMs,
    required this.label,
    required this.isActive,
    required this.isSubmitZone,
    required this.colorScheme,
  });

  final int remainingMs;
  final String label;
  final bool isActive;

  /// True for the local player's active cell once it drops into the final
  /// headroom before the deadline, shows a "Submit!" nudge.
  final bool isSubmitZone;
  final ColorScheme colorScheme;

  bool get _isUrgent => remainingMs < 60000;

  Color _timeColor(AppSemanticColors semanticColors) {
    if (_isUrgent && isActive) return colorScheme.onErrorContainer;
    if (isActive) return semanticColors.onInfoContainer;
    return colorScheme.onSurfaceVariant;
  }

  Color _backgroundColor(AppSemanticColors semanticColors) {
    if (_isUrgent && isActive) return colorScheme.errorContainer;
    if (isActive) return semanticColors.infoContainer;
    return colorScheme.surfaceContainerHighest;
  }

  String get _formatted {
    final totalSeconds = (remainingMs + 999) ~/ 1000;
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final semanticColors = AppSemanticColors.of(context);

    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _backgroundColor(semanticColors),
        borderRadius: BorderRadius.circular(8),
        border: isActive
            ? Border.all(
                color: _isUrgent ? colorScheme.error : semanticColors.info,
              )
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isSubmitZone ? 'Submit!' : label,
            style:
                (isSubmitZone
                        ? textTheme.labelSmallEmphasized
                        : textTheme.labelSmall)
                    ?.copyWith(
                      color: isActive
                          ? (_isUrgent
                                ? colorScheme.onErrorContainer
                                : semanticColors.onInfoContainer)
                          : colorScheme.onSurfaceVariant,
                    ),
          ),
          const SizedBox(height: 4),
          Text(
            _formatted,
            style:
                (isActive
                        ? textTheme.titleMediumEmphasized
                        : textTheme.titleMedium)
                    ?.copyWith(color: _timeColor(semanticColors)),
          ),
        ],
      ),
    );
  }
}
