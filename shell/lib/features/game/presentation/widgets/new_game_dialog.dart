import 'package:eigen_shell/shared/widgets/refusal_snack_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eigen_shell/core/navigation/game_navigation.dart';
import 'package:go_router/go_router.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_client/runtime.dart';

import 'package:eigen_shell/features/game/presentation/widgets/timing_selector.dart';

/// Dialog for creating a new game.
///
/// Each map key is a [SegmentedButton] label; each value declares the
/// valid range and optional quick-pick presets.
class NewGameDialog extends ConsumerStatefulWidget {
  const NewGameDialog({super.key});

  @override
  ConsumerState<NewGameDialog> createState() => _NewGameDialogState();
}

class _NewGameDialogState extends ConsumerState<NewGameDialog> {
  GameAccess _access = GameAccess.public;
  late GameModule _module;
  late Map<String, TimingModeConfig> _options;
  // Resolved timing from the shared TimingSelector; seeded with its default so
  // there is no null window before the first interaction.
  late ResolvedTiming _timing;

  // Plain fields: never displayed, only consumed at submit.
  Map<String, dynamic> _gameConfig = {};
  late int _minPlayers;
  late int _maxPlayers;
  Widget? _creationConfigWidget;
  bool _isLoading = false;
  String? _creationId;

  void _changeSettings(VoidCallback change) {
    _creationId = null;
    setState(change);
  }

  // Rated toggle: on by default. Only meaningful when the config is rating-
  // eligible (see [GameRules.ratingPool]); the server is the final authority.
  bool _rated = true;

  @override
  void initState() {
    super.initState();
    _module = ref.read(currentGameModuleProvider);
    _gameConfig = Map.of(_module.defaultConfig);
    _options = _module.timingForConfig(_gameConfig);
    _timing = TimingSelector.initial(_options);
    final (min, max) = _module.playersForConfig(_gameConfig);
    _minPlayers = min;
    _maxPlayers = max;
    _creationConfigWidget = _module.buildCreationConfig(
      // Rebuild on config change so the rating toggle's eligibility (which depends
      // on the config) recomputes locally via [GameRules.ratingPool].
      onChanged: (config) => _changeSettings(() {
        _gameConfig = config;
        _options = _module.timingForConfig(config);
        _timing = TimingSelector.initial(_options, current: _timing);
        final (newMin, newMax) = _module.playersForConfig(config);
        _minPlayers = newMin;
        _maxPlayers = newMax;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // Guests cannot have friends and always play unrated, so the Friends access
    // segment is shown-but-disabled and the Rated toggle is hidden (the server
    // enforces both regardless).
    final isAnonymous = ref.watch(isAnonymousProvider);

    // Local rating eligibility (the Dart twin of the server's
    // GameRules.ratingPool, which recomputes the authoritative pool at
    // creation). Creation targets the latest version's rules. Null pool ⇒ this
    // config is casual-only, so the toggle is hidden; guests are always
    // unrated.
    final rules = _module.latestRules;
    final pool = rules.ratingPool((
      access: _access,
      turnSeconds: _timing.turnSeconds,
      budgetSeconds: _timing.budgetSeconds,
      incrementSeconds: _timing.incrementSeconds,
      minPlayers: _minPlayers,
      maxPlayers: _maxPlayers,
      config: rules.parseConfig(_gameConfig),
    ));
    final ratingEligible = !isAnonymous && pool != null;
    final effectiveRated = ratingEligible && _rated;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Access ────────────────────────────────────────────────
        Text('Access', style: textTheme.labelLarge),
        const SizedBox(height: 8),
        AdaptiveSingleChoice<GameAccess>(
          choices: [
            const AdaptiveChoice(value: GameAccess.public, label: 'Public'),
            const AdaptiveChoice(value: GameAccess.private, label: 'Private'),
            if (!isAnonymous || ref.watch(appConfigProvider).engine.canRegister)
              AdaptiveChoice(
                value: GameAccess.friends,
                label: 'Friends',
                enabled: !isAnonymous,
              ),
          ],
          value: _access,
          label: 'Access',
          onChanged: (selection) => _changeSettings(() => _access = selection),
        ),
        const SizedBox(height: 16),

        // ── Timing ────────────────────────────────────────────────
        TimingSelector(
          configs: _options,
          value: _timing,
          enabled: !_isLoading,
          onChanged: (timing) => _changeSettings(() => _timing = timing),
        ),

        // ── Game-specific config ──────────────────────────────────
        if (_creationConfigWidget != null) ...[
          const SizedBox(height: 16),
          _creationConfigWidget!,
        ],

        // ── Rated toggle ──────────────────────────────────────────
        // Shown only when this config is rating-eligible (and the user is
        // not a guest), decided locally by GameRules.ratingPool. An
        // ineligible config is casual-only, so there is nothing to toggle.
        if (ratingEligible) ...[
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Rated'),
            value: _rated,
            onChanged: (v) => _changeSettings(() => _rated = v),
          ),
        ],

        // Local Rated/Casual badge derived from GameRules.ratingPool (the
        // server recomputes the authoritative pool at creation).
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(
              effectiveRated
                  ? Icons.emoji_events_outlined
                  : Icons.sports_esports_outlined,
              size: 16,
              color: colorScheme.onSurfaceVariant,
            ),
            Text(
              effectiveRated ? 'Rated · $pool' : 'Casual',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('New Game', style: textTheme.headlineSmall),
              const SizedBox(height: 16),
              Flexible(child: SingleChildScrollView(child: content)),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: _actions(context, effectiveRated),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, bool rated) => [
    TextButton(
      onPressed: _isLoading ? null : () => Navigator.pop(context),
      child: const Text('Cancel'),
    ),
    FilledButton(
      onPressed: _isLoading ? null : () => _createGame(rated),
      child: _isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Text('Create'),
    ),
  ];

  Future<void> _createGame(bool rated) async {
    setState(() => _isLoading = true);
    final creationId = _creationId ??= newGameCreationId();
    try {
      final gameId = await ref
          .read(gameRepositoryProvider)
          .createGame(
            creationId: creationId,
            access: _access,
            turnSeconds: _timing.turnSeconds,
            budgetSeconds: _timing.budgetSeconds,
            incrementSeconds: _timing.incrementSeconds,
            minPlayers: _minPlayers,
            maxPlayers: _maxPlayers,
            config: _gameConfig,
            rated: rated,
            schemaVersion: _module.latestSchemaVersion,
          );
      _creationId = null;
      ref
          .read(analyticsServiceProvider)
          .gameCreated(
            gameId: gameId.gameId,
            access: _access.name,
            timingMode: _timing.mode,
            rated: rated,
          );
      if (!mounted) return;
      Navigator.pop(context);
      GoRouter.of(context).openGame(gameId.gameId);
    } catch (e) {
      // A server rejection is definitive. A transport failure may have lost a
      // successful response, so retain the identity and converge on retry.
      if (e is EngineException && e.isRejection) _creationId = null;
      if (!mounted) return;
      setState(() => _isLoading = false);
      showRefusal(context, ref, e);
      // The update action belongs to the underlying scaffold.
      if (e case EngineException(code: ErrorCode.clientUpdateRequired)) {
        Navigator.pop(context);
      }
    }
  }
}
