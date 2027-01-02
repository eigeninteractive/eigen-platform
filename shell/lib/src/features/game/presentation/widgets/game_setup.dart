import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:flutter/widgets.dart';

/// One configuration and its derived choices, shared by both creation forms.
final class GameSetup<C> {
  GameSetup(this.rules, this.config)
    : limits = rules.playerLimits(config),
      timing = rules.timingOptions(config);

  final GameRules<dynamic, dynamic, C> rules;
  final C config;
  final PlayerLimits limits;
  final Map<String, TimingModeConfig> timing;

  Map<String, dynamic> get json => rules.serializeConfig(config);

  Widget? build(BuildContext context, ValueChanged<GameSetup<C>> onChanged) =>
      rules.buildCreationConfig(
        context,
        config,
        (next) => onChanged(GameSetup(rules, next)),
      );
}

/// Keep the submitted settings and retry identity together until the request
/// settles. Custom controls can receive keyboard as well as pointer input.
class CreationDialog extends StatelessWidget {
  const CreationDialog({super.key, required this.busy, required this.child});

  final bool busy;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: !busy,
    child: ExcludeFocus(
      excluding: busy,
      child: AbsorbPointer(absorbing: busy, child: child),
    ),
  );
}
