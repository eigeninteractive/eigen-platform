/// The one file an app points at to become a game.
///
/// [RpsModule] is the version-independent container: the registry of
/// [GameRules] units, plus the settings and About UI. Everything that depends
/// on a `schemaVersion` lives in a unit under `v1/`; nothing here branches on
/// version, because creation always targets the newest.
library;

import 'package:eigen_flutter/eigen_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'v1/payloads.dart';
import 'v1/rules.dart';

/// Rock–Paper–Scissors.
class RpsModule extends GameModule {
  const RpsModule();

  /// One entry today. A breaking rules change adds `2: RpsRulesV2()` and keeps
  /// this one until every v1 match has drained; infra picks the unit from the
  /// match's own `schemaVersion`, so both generations play side by side.
  @override
  Map<int, GameRules> get versions => const {1: RpsRulesV1()};

  @override
  WidgetBuilder get settingsBuilder =>
      (context) => RpsPreferences.store.build(
        (context, prefs, save) => SwitchListTile(
          title: const Text('Show the opening hint'),
          value: prefs.showHint,
          onChanged: save == null
              ? null
              : (enabled) => save(prefs.copyWith(showHint: enabled)),
        ),
      );

  @override
  Widget buildRules(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('How to play', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(
          'Both players throw at the same time. Rock blunts scissors, '
          'scissors cut paper, paper covers rock. Matching throws draw the '
          'round and nobody scores.',
        ),
        const SizedBox(height: 16),
        Text('Winning', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(
          'The first player to reach the target number of round wins takes '
          'the match. Drawn rounds are replayed and do not count.',
        ),
        const SizedBox(height: 16),
        Text('The clock', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(
          'On a timed match, a player who lets the clock run out forfeits. If '
          'both run out in the same round, the match is drawn.',
        ),
      ],
    );
  }
}
