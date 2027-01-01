part of 'game_screen.dart';

/// The active/finished game board and status.
///
/// Uses the game's [GameRules] version unit to render game-specific content,
/// keeping
/// [game_screen.dart] decoupled from any concrete game implementation.
///
/// Owns [gameFrameProvider] and [gamePlayersProvider] subscriptions so
/// observation updates rebuild only this widget, not the parent [_GameBody].
class _ActiveGameContent extends ConsumerWidget {
  const _ActiveGameContent({
    required this.session,
    required this.isSubmittingAction,
    required this.isForfeiting,
    required this.onAction,
    required this.onRefresh,
    required this.onForfeit,
  });

  final GameSession session;
  final bool isSubmittingAction;
  final bool isForfeiting;
  final Future<ActionSubmitResult> Function(Map<String, dynamic>, int) onAction;
  final VoidCallback onRefresh;
  final VoidCallback onForfeit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // gameConfigProvider (data layer) is the single authority on whether this
    // build can load the game; here we only render its verdict. A game from
    // a newer build surfaces as UnsupportedGameSchemaException.
    final configAsync = ref.watch(
      gameConfigProvider(gameId: session.snapshot.gameId),
    );
    if (configAsync.error is UnsupportedGameSchemaException) {
      return const _UpdateRequiredContent();
    }

    final config = configAsync.value;
    // Resolved before the config (the config provider awaits it), so a
    // non-null config implies non-null rules.
    final rules = ref
        .watch(gameRulesProvider(gameId: session.snapshot.gameId))
        .value;
    final gamePlayersAsync = ref.watch(
      gamePlayersProvider(gameId: session.snapshot.gameId),
    );

    // Essentials that don't depend on the live observation stream come first,
    // so a non-participant (who has no frame stream) can be handled before we
    // touch the frame.
    if (config == null || rules == null || !gamePlayersAsync.hasValue) {
      return const _LoadingGame();
    }

    final gamePlayers = gamePlayersAsync.value!;

    // A non-participant has no observation rows and no per-seat frame stream,
    // so the live board can never render for them; it would spin forever.
    // Offer the replay (finished) or a wait message (active) instead.
    final mySeat = gamePlayers.mySeat;
    if (mySeat is! Seated) {
      return _NonParticipantContent(game: session.snapshot);
    }
    final mySeatIndex = mySeat.index;

    final frame = ref.watch(gameFrameProvider(gameId: session.snapshot.gameId));
    if (frame == null) {
      return const _LoadingGame();
    }

    // A projection of the session, so it needs no fetch and no invalidation:
    // outcomes ride the finishing frame. Empty while the game is running.
    final outcomes = ref.watch(
      gameOutcomesProvider(gameId: session.snapshot.gameId),
    );

    // The offline copy of a server game remains inspectable.
    final local = ref
        .watch(isLocalGameProvider(gameId: session.snapshot.gameId))
        .value;
    final readOnly = local != true && ref.watch(isOfflineProvider);

    final active = session.status == GameStatus.active;
    final game = session.snapshot;
    final busy = isSubmittingAction || isForfeiting;
    final link = !active && game.access == GameAccess.public
        ? gameReplayLink(
            game.gameId,
            appHost: ref.watch(appConfigProvider).engine.appHost,
          )
        : null;
    final module = ref.watch(currentGameModuleProvider);
    return MatchControls(
      rulesBuilder: module.buildRules,
      settingsBuilder: module.settingsBuilder,
      onBack: () => GoRouter.of(context).closeGame(),
      onRefresh: active && local == false && !busy ? onRefresh : null,
      onForfeit: active && !readOnly && !busy ? onForfeit : null,
      onWatchReplay: active
          ? null
          : () => GoRouter.of(context).openGame(game.gameId, replay: true),
      onShareReplay: link == null
          ? null
          : () => SharePlus.instance.share(
              ShareParams(text: 'Replay this game: $link'),
            ),
      clock: active ? _clock(frame, mySeatIndex) : null,
      child: rules.render(
        config: config,
        frame: frame,
        previous: ref.watch(
          gameFrameProvider(gameId: session.snapshot.gameId, previous: true),
        ),
        gameStatus: session.status,
        outcomes: outcomes,
        actionPending: busy,
        readOnly: readOnly,
        submit: (actionJson) => onAction(actionJson, frame.version),
        onInvalidAction: () => unawaited(HapticFeedback.selectionClick()),
        playersContext: gamePlayers,
      ),
    );
  }

  Widget? _clock(GameFrame<Object?> frame, int seat) {
    final timing = frame.timing;
    if (timing.playerTimes != null) {
      return BudgetClock(frame: frame, myPlayerIndex: seat);
    }
    if (timing.deadline case final deadline?) {
      return TurnCountdown(deadline: deadline);
    }
    return null;
  }
}

/// Shown when a non-participant opens a public game.
///
/// A non-participant has no observation frames to render live, so a finished
/// game offers its replay and an in-progress game asks the viewer to come back.
class _NonParticipantContent extends StatelessWidget {
  const _NonParticipantContent({required this.game});

  final Session game;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isFinished = game.status == GameStatus.finished;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isFinished ? Icons.play_circle_outline : Icons.hourglass_top,
            size: 48,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            isFinished
                ? 'This game has finished.'
                : 'Game in progress. The replay will be available when it '
                      'finishes.',
            style: textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          if (isFinished)
            FilledButton.icon(
              onPressed: () =>
                  GoRouter.of(context).openGame(game.gameId, replay: true),
              icon: const Icon(Icons.play_circle_outline),
              label: const Text('Watch replay'),
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => GoRouter.of(context).closeGame(),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Back'),
          ),
        ],
      ),
    );
  }
}

/// Outlined cancel button with loading spinner state.
class _CancelButton extends StatelessWidget {
  const _CancelButton({
    required this.isCancelling,
    required this.onCancel,
    required this.label,
  });

  final bool isCancelling;
  final VoidCallback onCancel;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: isCancelling ? null : onCancel,
      style: OutlinedButton.styleFrom(
        foregroundColor: colorScheme.error,
        side: BorderSide(color: colorScheme.error),
      ),
      icon: isCancelling
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.cancel_outlined),
      label: Text(label),
    );
  }
}
