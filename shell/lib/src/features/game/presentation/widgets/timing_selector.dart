import 'package:material_ui/material_ui.dart';
import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/shell_support.dart';

/// Timing values resolved from a [TimingSelector], ready for the create RPCs.
typedef ResolvedTiming = ({
  String key,
  String mode, // 'untimed' | 'per_action' | 'budget'
  int? turnSeconds,
  int? budgetSeconds,
  int? incrementSeconds,
});

/// A controlled picker shared by the lobby and bot dialogs.
class TimingSelector extends StatelessWidget {
  const TimingSelector({
    super.key,
    required this.configs,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final Map<String, TimingModeConfig> configs;
  final ResolvedTiming value;
  final ValueChanged<ResolvedTiming> onChanged;
  final bool enabled;

  /// Retain the selected band and values across settings changes when possible.
  /// A new band starts at its first preset or its lower bounds.
  static ResolvedTiming initial(
    Map<String, TimingModeConfig> configs, {
    String? initialKey,
    ResolvedTiming? current,
  }) {
    final key = configs.containsKey(current?.key)
        ? current!.key
        : configs.containsKey(initialKey)
        ? initialKey!
        : configs.keys.first;
    final prior = current?.key == key ? current : null;
    return switch (configs[key]!) {
      UntimedConfig() => (
        key: key,
        mode: 'untimed',
        turnSeconds: null,
        budgetSeconds: null,
        incrementSeconds: null,
      ),
      final PerActionConfig c => (
        key: key,
        mode: 'per_action',
        turnSeconds:
            (prior?.turnSeconds ?? c.presets.firstOrNull ?? c.minSeconds).clamp(
              c.minSeconds,
              c.maxSeconds,
            ),
        budgetSeconds: null,
        incrementSeconds: null,
      ),
      final BudgetConfig c => (
        key: key,
        mode: 'budget',
        turnSeconds: null,
        budgetSeconds:
            (prior?.budgetSeconds ??
                    c.presets.firstOrNull?.budget ??
                    c.minBudgetSeconds)
                .clamp(c.minBudgetSeconds, c.maxBudgetSeconds),
        incrementSeconds:
            (prior?.incrementSeconds ??
                    c.presets.firstOrNull?.increment ??
                    c.minIncrementSeconds)
                .clamp(c.minIncrementSeconds, c.maxIncrementSeconds),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final selected = configs[value.key]!;

    // Nothing to choose when the game offers only untimed play (the default
    // spec); don't render a lone "Timing" header with no control under it.
    if (configs.length == 1 && selected is UntimedConfig) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Timing', style: textTheme.labelLarge),
        const SizedBox(height: 8),
        if (configs.length > 1) ...[
          AdaptiveSingleChoice<String>(
            choices: [
              for (final key in configs.keys)
                AdaptiveChoice(value: key, label: key),
            ],
            value: value.key,
            enabled: enabled,
            label: 'Timing mode',
            onChanged: (key) => onChanged(initial(configs, initialKey: key)),
          ),
          const SizedBox(height: 12),
        ],
        switch (selected) {
          UntimedConfig() => const SizedBox.shrink(),
          final PerActionConfig c => _PerActionPanel(
            config: c,
            value: value.turnSeconds!.toDouble(),
            enabled: enabled,
            onChanged: (v) => onChanged((
              key: value.key,
              mode: value.mode,
              turnSeconds: v.round(),
              budgetSeconds: null,
              incrementSeconds: null,
            )),
          ),
          final BudgetConfig c => _BudgetPanel(
            config: c,
            budgetSeconds: value.budgetSeconds!.toDouble(),
            incrementSeconds: value.incrementSeconds!.toDouble(),
            enabled: enabled,
            onChanged: (budget, increment) => onChanged((
              key: value.key,
              mode: value.mode,
              turnSeconds: null,
              budgetSeconds: budget.round(),
              incrementSeconds: increment.round(),
            )),
          ),
        },
      ],
    );
  }
}

class _PerActionPanel extends StatelessWidget {
  const _PerActionPanel({
    required this.config,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final PerActionConfig config;
  final double value;
  final bool enabled;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final presets = config.presets.where(
      (seconds) => seconds >= config.minSeconds && seconds <= config.maxSeconds,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (presets.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: presets.map((p) {
              return ChoiceChip(
                label: Text(_formatDuration(p)),
                selected: value.round() == p,
                onSelected: enabled ? (_) => onChanged(p.toDouble()) : null,
              );
            }).toList(),
          ),
          const SizedBox(height: 4),
        ],
        if (config.maxSeconds > config.minSeconds)
          Slider(
            min: config.minSeconds.toDouble(),
            max: config.maxSeconds.toDouble(),
            value: value.clamp(
              config.minSeconds.toDouble(),
              config.maxSeconds.toDouble(),
            ),
            divisions: _sliderDivisions(config.minSeconds, config.maxSeconds),
            onChanged: enabled ? onChanged : null,
          ),
        Center(
          child: Text(
            '${_formatDuration(value.round())} per turn',
            style: textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

// ── Budget timing panel ──────────────────────────────────────────────────────

class _BudgetPanel extends StatelessWidget {
  const _BudgetPanel({
    required this.config,
    required this.budgetSeconds,
    required this.incrementSeconds,
    required this.enabled,
    required this.onChanged,
  });

  final BudgetConfig config;
  final double budgetSeconds;
  final double incrementSeconds;
  final bool enabled;
  final void Function(double, double) onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasIncrementRange =
        config.maxIncrementSeconds > config.minIncrementSeconds;

    final presets = config.presets.where(
      (p) =>
          p.budget >= config.minBudgetSeconds &&
          p.budget <= config.maxBudgetSeconds &&
          p.increment >= config.minIncrementSeconds &&
          p.increment <= config.maxIncrementSeconds,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Preset pairs: each chip sets both sliders.
        if (presets.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: presets.map((p) {
              final label = p.increment > 0
                  ? '${_formatDuration(p.budget)}+${p.increment}s'
                  : _formatDuration(p.budget);
              return ChoiceChip(
                label: Text(label),
                selected:
                    budgetSeconds.round() == p.budget &&
                    incrementSeconds.round() == p.increment,
                onSelected: enabled
                    ? (_) {
                        onChanged(p.budget.toDouble(), p.increment.toDouble());
                      }
                    : null,
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
        ],

        // Bank slider.
        Text('Bank', style: textTheme.labelMedium),
        if (config.maxBudgetSeconds > config.minBudgetSeconds)
          Slider(
            min: config.minBudgetSeconds.toDouble(),
            max: config.maxBudgetSeconds.toDouble(),
            value: budgetSeconds.clamp(
              config.minBudgetSeconds.toDouble(),
              config.maxBudgetSeconds.toDouble(),
            ),
            divisions: _sliderDivisions(
              config.minBudgetSeconds,
              config.maxBudgetSeconds,
            ),
            onChanged: enabled ? (v) => onChanged(v, incrementSeconds) : null,
          ),
        Center(
          child: Text(
            _formatDuration(budgetSeconds.round()),
            style: textTheme.bodySmall,
          ),
        ),

        // Increment slider, only when the range is non-trivial.
        if (hasIncrementRange) ...[
          const SizedBox(height: 8),
          Text('Increment', style: textTheme.labelMedium),
          Slider(
            min: config.minIncrementSeconds.toDouble(),
            max: config.maxIncrementSeconds.toDouble(),
            value: incrementSeconds.clamp(
              config.minIncrementSeconds.toDouble(),
              config.maxIncrementSeconds.toDouble(),
            ),
            divisions: config.maxIncrementSeconds - config.minIncrementSeconds,
            onChanged: enabled ? (v) => onChanged(budgetSeconds, v) : null,
          ),
          Center(
            child: Text(
              '${incrementSeconds.round()}s per move',
              style: textTheme.bodySmall,
            ),
          ),
        ] else if (config.minIncrementSeconds > 0) ...[
          // Fixed increment: show as a label, no slider needed.
          const SizedBox(height: 4),
          Center(
            child: Text(
              '+ ${config.minIncrementSeconds}s per move',
              style: textTheme.bodySmall,
            ),
          ),
        ],
      ],
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────────

/// Number of discrete steps for a slider spanning [min]–[max] seconds.
int _sliderDivisions(int min, int max) {
  final range = max - min;
  if (range < 30) return range;
  if (range <= 300) return range ~/ 30;
  if (range <= 7200) return range ~/ 60;
  if (range <= 86400) return range ~/ 1800;
  return range ~/ 3600;
}

/// Human-readable duration string: "30s", "5m", "2h 30m", "1d".
String _formatDuration(int seconds) {
  if (seconds < 60) return '${seconds}s';
  if (seconds < 3600) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return s == 0 ? '${m}m' : '${m}m ${s}s';
  }
  if (seconds < 86400) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }
  return '${seconds ~/ 86400}d';
}
