/// One timing band offered in the game creation dialog.
sealed class TimingModeConfig {
  const TimingModeConfig();
}

/// No time limit. Players act at any pace. No additional controls rendered.
class UntimedConfig extends TimingModeConfig {
  const UntimedConfig();
}

/// Each turn gets a fresh fixed window of [minSeconds]–[maxSeconds].
///
/// The dialog renders a slider for a range, with optional [presets] shown as quick-pick chips.
class PerActionConfig extends TimingModeConfig {
  const PerActionConfig({
    this.minSeconds = 30,
    required this.maxSeconds,
    this.presets = const [],
  }) : assert(minSeconds > 0),
       assert(maxSeconds >= minSeconds);

  final int minSeconds;
  final int maxSeconds;

  /// Optional quick-pick values (seconds). Should lie within
  /// [[minSeconds], [maxSeconds]]. Tapping a chip sets the slider.
  final List<int> presets;
}

/// Each player has a personal time bank that drains while they act
/// (Fischer increment).
///
/// The dialog renders separate bank and increment sliders, with optional [presets]
/// shown as quick-pick chips (each preset sets both sliders simultaneously).
class BudgetConfig extends TimingModeConfig {
  const BudgetConfig({
    this.minBudgetSeconds = 120,
    required this.maxBudgetSeconds,
    this.minIncrementSeconds = 0,
    this.maxIncrementSeconds = 60,
    this.presets = const [],
  }) : assert(minBudgetSeconds > 0),
       assert(maxBudgetSeconds >= minBudgetSeconds),
       assert(minIncrementSeconds >= 0),
       assert(maxIncrementSeconds >= minIncrementSeconds);

  final int minBudgetSeconds;
  final int maxBudgetSeconds;
  final int minIncrementSeconds;
  final int maxIncrementSeconds;

  /// Optional quick-pick pairs. Each record sets both the bank and increment
  /// sliders. Label rendered as "3m+2s" or "10m" when increment is 0.
  final List<({int budget, int increment})> presets;
}
