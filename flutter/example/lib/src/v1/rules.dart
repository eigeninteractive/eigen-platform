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
import 'package:flutter/widgets.dart';

import 'board.dart';
import 'local_rules.dart';
import 'models.dart';

/// The v1 rules unit, registered under key `1` in [RpsModule.versions].
class RpsRulesV1 extends RpsV1RulesBase {
  const RpsRulesV1();

  /// The legality half of the TS `applyAction`, transcribed.
  ///
  /// Two conditions, and they are the same two the server checks: the seat's
  /// main turn has to be active, and it must not have already thrown this
  /// round. `pending` here is this seat's *masked* projection (see
  /// [previewAction]) so in live play it holds at most your own seat, which
  /// is all this check needs.
  @override
  bool isValidAction({
    required RpsV1Observation obs,
    required List<int> pending,
    required RpsV1Action data,
    required int playerIndex,
    required RpsV1Config config,
  }) => pending.contains(playerIndex) && !obs.committedBy(playerIndex);

  // Keep the default null preview. A throw might reveal the round or
  // just record our move, depending on a hidden opponent commitment.
  @override
  Widget buildContent(RpsV1Context context) => MatchScaffold(
    child: RpsBoard(context: context, rules: this),
  );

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

  @override
  bool botSeatable(BotSeatableArgs<RpsV1Config> args) => true;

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
