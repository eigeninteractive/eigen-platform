/// Render a typed match position in a widget test or tutorial without a session.
library;

import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/src/core/game/game_module.dart';
import 'package:eigen_flutter/src/features/game/presentation/widgets/match_controls.dart';
import 'package:eigen_flutter/src/core/replica/replica_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the real board with default preferences and no live commands.
/// Supply a seat-specific observation, never private server state.
/// Handle [onAction] locally for a guided move. Rebuild with the resulting
/// frame yourself. By default, submissions are rejected.
Widget previewMatch<O, A, C>({
  required GameRules<O, A, C> rules,
  required C config,
  required GameFrame<O> frame,
  required PlayersContext players,
  Future<ActionSubmitResult> Function(A action)? onAction,
}) => ProviderScope(
  overrides: [accountReplicaProvider.overrideWith((ref) async => null)],
  child: MatchControls(
    onBack: () {},
    rulesBuilder: (_) => const SizedBox.shrink(),
    child: rules.buildContent(
      GameContentContext<O, A, C>(
        rules: rules,
        frame: frame,
        config: config,
        playersContext: players,
        transition: null,
        gameStatus: GameStatus.active,
        outcomes: const [],
        actionPending: false,
        onInvalidAction: () {},
        onAction: onAction ?? (_) async => ActionSubmitResult.rejected,
      ),
    ),
  ),
);
