/// Render a typed match position in a widget test or tutorial without a session.
library;

import 'package:eigen_flutter/eigen_flutter.dart';
import 'package:eigen_flutter/core/replica/replica_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the real board with default preferences and no live commands.
/// Supply a seat-specific observation, never private server state.
Widget previewMatch<O, A, C>({
  required GameRules<O, A, C> rules,
  required C config,
  required GameFrame<O> frame,
  required PlayersContext players,
}) => ProviderScope(
  overrides: [accountReplicaProvider.overrideWith((ref) async => null)],
  child: MatchControls(
    onBack: () {},
    rulesBuilder: (_) => const SizedBox.shrink(),
    child: rules.render(
      frame: frame,
      config: config,
      playersContext: players,
      previous: null,
      gameStatus: GameStatus.active,
      outcomes: const [],
      actionPending: false,
      onInvalidAction: () {},
      submit: (_) async => ActionSubmitResult.rejected,
    ),
  ),
);
