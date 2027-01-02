import 'game_setup.dart';

import 'package:material_ui/material_ui.dart';
import 'package:eigen_shell/src/shared/widgets/busy_indicator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eigen_shell/src/core/navigation/game_navigation.dart';
import 'package:go_router/go_router.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_shell/src/features/game/presentation/widgets/timing_selector.dart';
import 'package:eigen_shell/src/features/store/providers/store_providers.dart';
import 'package:eigen_shell/src/shared/widgets/refusal_snack_bar.dart';

/// Solo-game picker. Choose a bot for each additional
/// seat and start a solo game (you + bots) immediately, with no waiting room.
///
/// Fully generic: nothing branches on the game's identity. The bot seat
/// count is `playerLimits(config) - 1`: the game's own `buildCreationConfig`
/// carries the player count for variable-count games, and a generic count
/// selector appears only when the game exposes a true range (`min < max`).
///
/// Every seat defaults to the first available bot; the user overrides only the
/// seats they care about. **Timing selects where the game is played**: an
/// *untimed* game runs on the device against bots this build ships brains for,
/// needs no network at all, and is carried to the server afterwards; a *timed*
/// game is created on the server and its bots are dispatched there, which is
/// why it needs a deadline (dispatch is single-attempt, so the clock is the
/// only thing that resolves a bot which never moves). The server enforces the
/// same partition; switching timing re-derives the usable list, and any seat
/// whose bot is no longer usable falls back to the default, so no invalid
/// combination can be submitted.
class PlayVsBotDialog extends ConsumerStatefulWidget {
  const PlayVsBotDialog({super.key});

  @override
  ConsumerState<PlayVsBotDialog> createState() => _PlayVsBotDialogState();
}

class _PlayVsBotDialogState extends ConsumerState<PlayVsBotDialog> {
  late int _totalPlayers;
  // Resolved timing from the shared TimingSelector; seeded with its default.
  late ResolvedTiming _timing;
  late GameSetup _setup;
  // Sparse per-seat overrides: only seats the user explicitly changed. Every
  // other seat derives the default (first available bot) at build time, so there
  // is no list to keep sized and no state mutation during build.
  final Map<int, String> _seatOverrides = {};
  bool _creating = false;
  String? _creationId;

  void _changeSettings(VoidCallback change) {
    if (!mounted || _creating) return;
    _creationId = null;
    setState(change);
  }

  @override
  void initState() {
    super.initState();
    final module = ref.read(currentGameModuleProvider);
    final rules = module.latestRules;
    _setup = GameSetup(rules, rules.defaultConfig);
    _totalPlayers = _setup.limits.minPlayers;
    // Open in a mode that actually has opponents. The bot catalog is already warm
    // (prewarmed at auth + keepAlive), so we can decide here rather than guess.
    _timing = TimingSelector.initial(
      _setup.timing,
      initialKey: _bestTimingKey(module),
    );
  }

  /// Prefer a playable local mode, then a server mode. If neither works yet,
  /// start with the first mode so the player can change the variant.
  String? _bestTimingKey(GameModule module) {
    String? untimedKey;
    String? timedKey;
    for (final entry in _setup.timing.entries) {
      if (entry.value is UntimedConfig) {
        untimedKey ??= entry.key;
      } else {
        timedKey ??= entry.key;
      }
    }
    // Catalog not loaded yet (it normally is, via prewarm): best-effort untimed.
    final bots = ref.read(availableBotsProvider).value;
    if (bots == null) return untimedKey;

    if (untimedKey != null &&
        ref.read(localPlayAvailableProvider) &&
        _usableBots(bots, module, timed: false).isNotEmpty) {
      return untimedKey;
    }
    if (_usableBots(bots, module, timed: true).isNotEmpty) return timedKey;
    return null;
  }

  /// Bots this build can seat for the chosen timing.
  ///
  /// The two arms ask different questions. A timed game is created on the
  /// server, so a bot qualifies when the server can dispatch it: the schema
  /// fits, the game's own `botSeatable` accepts it, and it is not a bot whose
  /// brain only exists on the device. An untimed game is played here, so a bot
  /// qualifies when *this build* can run it, which is what [usableLocalBots]
  /// answers.
  ///
  /// Guests are not excluded from either: a guest may play a bot, the game just
  /// comes out unrated.
  List<Bot> _usableBots(
    List<Bot> bots,
    GameModule module, {
    required bool timed,
  }) {
    if (!timed) {
      return usableLocalBots(bots, module, config: _setup.config);
    }
    final rules = module.latestRules;
    final gameConfig = _setup.config;
    return bots.where((b) {
      // Solo creation always targets the latest rules unit.
      if (!b.supportsGameSchema(module.latestSchemaVersion)) return false;
      // A bot whose only brain ships in the client cannot be woken by the
      // server, which refuses it at seating.
      if (b.type == BotType.local) return false;
      // Config gate: the game's own botSeatable rule decides which bots support
      // the chosen config (the Dart twin of the server's GameRules.botSeatable,
      // which enforces it at seating). Local UX only, with no network
      // round-trip per config.
      return rules.botSeatable((
        gameConfig: gameConfig,
        botConfig: b.config as Map<String, dynamic>,
      ));
    }).toList();
  }

  /// The bot id for opponent [seat]: the user's override if it is still usable,
  /// otherwise the default (first available bot).
  String _seatBot(int seat, List<Bot> usable) {
    final override = _seatOverrides[seat];
    if (override != null && usable.any((b) => b.id == override)) {
      return override;
    }
    return usable.first.id;
  }

  @override
  Widget build(BuildContext context) =>
      CreationDialog(busy: _creating, child: _dialog(context));

  Widget _dialog(BuildContext context) {
    final module = ref.watch(currentGameModuleProvider);
    final form = _setup.build(
      context,
      (next) => _changeSettings(() {
        _setup = next;
        _totalPlayers = _totalPlayers.clamp(
          next.limits.minPlayers,
          next.limits.maxPlayers,
        );
        _timing = TimingSelector.initial(
          next.timing,
          current: _timing,
          initialKey: _bestTimingKey(module),
        );
      }),
    );
    final botsAsync = ref.watch(availableBotsProvider);
    final timed = _timing.mode != 'untimed';
    final usable = switch (botsAsync) {
      AsyncData(:final value) => _usableBots(value, module, timed: timed),
      _ => const <Bot>[],
    };
    final opponents = _totalPlayers - 1;
    final needsConnection = timed && ref.watch(isOfflineProvider);
    final needsStorage =
        !timed && !ref.watch(localPlayAvailableProvider) && usable.isNotEmpty;
    final canPlay =
        !needsConnection &&
        !needsStorage &&
        !_creating &&
        usable.isNotEmpty &&
        opponents >= 1;
    // Marked only where the server seats the bot, the one place a tier is
    // charged. An untimed game is played on the device and is not priced.
    final access = timed ? knownAccess(ref) : null;
    final locked = {
      for (final bot in usable)
        if (seatingLocked(access, bot.tier)) bot.id,
    };

    return AlertDialog(
      title: const Text('New Solo Game'),
      content: SizedBox(
        width: 480,
        child: switch (botsAsync) {
          AsyncError(:final error) => Text(humanize(error)),
          AsyncData() => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (form != null) ...[form, const SizedBox(height: 16)],
                if (_setup.limits.minPlayers < _setup.limits.maxPlayers) ...[
                  _PlayersSelector(
                    min: _setup.limits.minPlayers,
                    max: _setup.limits.maxPlayers,
                    value: _totalPlayers,
                    enabled: !_creating,
                    onChanged: (n) => _changeSettings(() => _totalPlayers = n),
                  ),
                  const SizedBox(height: 16),
                ],
                TimingSelector(
                  configs: _setup.timing,
                  enabled: !_creating,
                  value: _timing,
                  onChanged: (timing) =>
                      _changeSettings(() => _timing = timing),
                ),
                if (_setup.timing.length != 1 || timed)
                  const SizedBox(height: 16),
                // Opponent selectors, filtered locally by module.botSeatable, so
                // they update instantly as the config changes (no refetch).
                if (needsConnection)
                  const Text('Timed games need a connection.')
                else if (needsStorage)
                  const Text('Untimed games need persistent storage.')
                else if (usable.isEmpty)
                  const Text('No bots support these settings.')
                else
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < opponents; i++)
                        _OpponentRow(
                          label: opponents == 1 ? 'Opponent' : 'Seat ${i + 2}',
                          value: _seatBot(i, usable),
                          bots: usable,
                          locked: locked,
                          enabled: !_creating,
                          onChanged: (id) =>
                              _changeSettings(() => _seatOverrides[i] = id),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          _ => const SizedBox(
            height: 80,
            child: Center(child: BusyIndicator()),
          ),
        },
      ),
      actions: [
        TextButton(
          onPressed: _creating ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: canPlay ? _start : null,
          child: _creating
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Play'),
        ),
      ],
    );
  }

  Future<void> _start() async {
    final module = ref.read(currentGameModuleProvider);
    final usable = _usableBots(
      ref.read(availableBotsProvider).value ?? const [],
      module,
      timed: _timing.mode != 'untimed',
    );
    if (usable.isEmpty) return;
    final opponents = _totalPlayers - 1;
    final botIds = [for (var i = 0; i < opponents; i++) _seatBot(i, usable)];
    final isLocal = _timing.mode == 'untimed';
    final creationId = isLocal ? null : (_creationId ??= newGameCreationId());

    setState(() => _creating = true);
    try {
      // Untimed means on the device: the id, the seed and the opening board are
      // minted here and no request is made, which is what lets this succeed
      // with no network. A timed game is the server's to create.
      final gameId = isLocal
          ? await ref.read(createLocalGameProvider)(
              config: _setup.json,
              botIds: botIds,
            )
          : (await ref
                    .read(gameRepositoryProvider)
                    .createSoloGame(
                      creationId: creationId!,
                      botIds: botIds,
                      schemaVersion: module.latestSchemaVersion,
                      minPlayers: _totalPlayers,
                      maxPlayers: _totalPlayers,
                      turnSeconds: _timing.turnSeconds,
                      budgetSeconds: _timing.budgetSeconds,
                      incrementSeconds: _timing.incrementSeconds,
                      config: _setup.json,
                    ))
                .session
                .gameId;
      _creationId = null;
      if (!mounted) return;
      Navigator.pop(context);
      GoRouter.of(context).openGame(gameId);
    } catch (e) {
      // Preserve an ambiguous operation across transport retry, but start a
      // fresh identity after a definitive server rejection.
      if (e is EngineException && e.isRejection) _creationId = null;
      if (!mounted) return;
      setState(() => _creating = false);
      showRefusal(context, ref, e);
      // The update action belongs to the underlying scaffold.
      if (e case EngineException(code: ErrorCode.clientUpdateRequired)) {
        Navigator.pop(context);
      }
    }
  }
}

/// Total-players selector, shown only when the game exposes a count range
/// (`min < max`); the opponent-seat count is the chosen value minus one.
class _PlayersSelector extends StatelessWidget {
  const _PlayersSelector({
    required this.min,
    required this.max,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final int min;
  final int max;
  final int value;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Players', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        AdaptiveSingleChoice<int>(
          choices: [
            for (var n = min; n <= max; n++)
              AdaptiveChoice(value: n, label: '$n'),
          ],
          value: value,
          enabled: enabled,
          label: 'Players',
          minimumSegmentWidth: 64,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// One opponent seat's bot selector, defaulting to the first available bot.
class _OpponentRow extends StatelessWidget {
  const _OpponentRow({
    required this.label,
    required this.value,
    required this.bots,
    required this.locked,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<Bot> bots;

  /// Ids of [bots] the account's known access does not include seating.
  final Set<String> locked;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: DropdownMenu<String>(
        key: ValueKey((label, value)),
        initialSelection: value,
        enabled: enabled,
        expandedInsets: EdgeInsets.zero,
        label: Text(label),
        dropdownMenuEntries: [
          for (final bot in bots)
            DropdownMenuEntry(
              value: bot.id,
              label: bot.displayName,
              trailingIcon: locked.contains(bot.id)
                  ? const Icon(
                      Icons.lock_outline,
                      semanticLabel: 'Not included in your access',
                    )
                  : null,
            ),
        ],
        onSelected: (id) {
          if (id != null) onChanged(id);
        },
      ),
    );
  }
}
