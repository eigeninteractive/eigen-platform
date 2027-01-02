/// Schema version 1 of Rock–Paper–Scissors on the client: the Dart twin of
/// the same-named TypeScript unit in
/// `server/examples/rps/src/module/v1.ts`.
///
/// The Worker validates moves and game creation. This unit provides immediate
/// feedback on the device. Shared fixtures check that both agree.
///
/// A version unit never branches on version. When the rules change
/// incompatibly, copy this file to `v2/`, change it there, and add the entry to
/// [RpsModule.versions]; matches created under v1 keep loading through this
/// unit until they drain.
library;

import 'package:eigen_flutter/eigen_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'board.dart';
import 'local_rules.dart';
import 'models.dart';

/// The v1 rules unit, registered under key `1` in [RpsModule.versions].
class RpsRulesV1 extends RpsV1RulesBase {
  const RpsRulesV1();

  @override
  RpsV1Config get defaultConfig => RpsV1Config(targetWins: 3);

  @override
  Widget buildCreationConfig(
    BuildContext context,
    RpsV1Config config,
    ValueChanged<RpsV1Config> onChanged,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Match length', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 8),
      SegmentedButton<int>(
        segments: [
          for (final wins in [1, 3, 5])
            ButtonSegment(value: wins, label: Text('First to $wins')),
        ],
        selected: {config.targetWins},
        onSelectionChanged: (selection) =>
            onChanged(RpsV1Config(targetWins: selection.single)),
      ),
    ],
  );

  // Eigen already checks eligibility. The observation tells us whether
  // this seat has already thrown, even when other commitments are hidden.
  @override
  bool isValidAction({
    required RpsV1Observation obs,
    required List<int> pending,
    required RpsV1Action data,
    required int playerIndex,
    required RpsV1Config config,
  }) => !obs.committedBy(playerIndex);

  // Keep the default null preview. A throw might reveal the round or
  // just record our move, depending on a hidden opponent commitment.
  @override
  Widget buildContent(RpsV1Context context) =>
      MatchScaffold(child: RpsBoard(context: context));

  @override
  PlayerLimits playerLimits(RpsV1Config config) =>
      const PlayerLimits(minPlayers: 2, maxPlayers: 2);

  @override
  Map<String, TimingModeConfig> timingOptions(RpsV1Config config) => const {
    'Per round': PerActionConfig(maxSeconds: 300, presets: [30, 60, 120]),
    'Time bank': BudgetConfig(
      maxBudgetSeconds: 600,
      presets: [(budget: 120, increment: 0), (budget: 180, increment: 2)],
    ),
    'Untimed': UntimedConfig(),
  };

  /// Display-only twin of the TS `ratingPool`. The server recomputes it at
  /// creation, so a wrong answer here only mis-renders the Rated toggle.
  @override
  String? ratingPool(RatingPoolArgs<RpsV1Config> args) =>
      args.access == GameAccess.public ? 'standard' : null;

  /// The offline half: the same four hooks, on the device. Declaring it is what
  /// makes this version playable with no network, and the shared fixtures keep
  /// it honest against the TypeScript unit.
  @override
  RpsLocalRulesV1 get local => const RpsLocalRulesV1();
}
