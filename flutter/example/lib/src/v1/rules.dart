/// Schema version 1 of Rock–Paper–Scissors on the client: the Dart twin of
/// the same-named TypeScript unit in
/// `server/examples/rps/src/module/v1.ts`.
///
/// The two halves split by authority, not by feature. The TS unit owns
/// everything that decides anything: `initialState`, `applyAction`,
/// `applyLifecycle`, `computeObservation`, and the Zod `schemas`. This unit
/// owns the codec, the legality check that greys out an illegal tap, the
/// optimism contract, and the rendering. Where the two overlap (legality, the
/// rating pool) they are transcriptions, and the shared fixtures under
/// `example/test/fixtures/v1/` are what keeps them transcriptions.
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
  Widget buildContent(RpsV1Context context) =>
      RpsBoard(context: context, rules: this);

  /// Use the generated clock bounds with our own labels and quick picks.
  @override
  Map<String, TimingModeConfig> timingOptions(RpsV1Config config) => {
    'Per round': RpsV1RulesBase.perAction(presets: const [30, 60, 120]),
    'Time bank': RpsV1RulesBase.budget(
      presets: const [(budget: 120, increment: 0), (budget: 180, increment: 2)],
    ),
    'Untimed': RpsV1RulesBase.untimed(),
  };

  /// Display-only twin of the TS `ratingPool`. The server recomputes it at
  /// creation, so a wrong answer here only mis-renders the Rated toggle.
  @override
  String? ratingPool(RatingPoolArgs args) =>
      args.access == GameAccess.public ? 'standard' : null;

  /// The offline half: the same four hooks, on the device. Declaring it is what
  /// makes this version playable with no network, and the shared fixtures keep
  /// it honest against the TypeScript unit.
  @override
  RpsLocalRulesV1 get local => const RpsLocalRulesV1();
}
