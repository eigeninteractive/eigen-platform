import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:eigen_shell/shared/widgets/brand_mark.dart';
import 'package:eigen_shell/shared/widgets/busy_indicator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eigen_shell/core/navigation/game_navigation.dart';
import 'package:go_router/go_router.dart';
import 'package:eigen_shell/features/game/presentation/widgets/new_game_dialog.dart';
import 'package:eigen_shell/features/game/presentation/widgets/play_vs_bot_dialog.dart';

import 'package:eigen_shell/features/game/presentation/extensions/game_ui.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/features/game/presentation/widgets/keep_local_games_card.dart';
import 'package:eigen_shell/features/game/presentation/widgets/turn_countdown.dart';
import 'package:eigen_shell/features/profile/providers/profile_providers.dart';
import 'package:eigen_client/eigen_client.dart';

/// Home actions and games share a scroll view, including the browser's
/// optional storage prompt. No overlay can obscure the last game or action.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(activeGamesProvider);
    final entries = games.value ?? const <GameSummary>[];
    final online = !ref.watch(isOfflineProvider);
    Future<void> refresh() => ref.read(syncCoordinatorProvider.notifier).run();

    return ConstrainedContentPane(
      maxWidth: 1200,
      child: AdaptiveLayoutBuilder(
        builder: (context, constraints, windowClass) {
          final grid = shouldUseCardGrid(
            windowClass: windowClass,
            textScaler: MediaQuery.textScalerOf(context),
          );
          return RefreshIndicator(
            onRefresh: refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (entries.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _StartGame(
                      loading: games.isLoading,
                      onRetry: games.hasError
                          ? () => ref.invalidate(activeGamesProvider)
                          : null,
                    ),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _GameActions(stacked: false),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Active Games',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMediumEmphasized,
                                    ),
                                    const _SyncedAgoLabel(),
                                  ],
                                ),
                              ),
                              if (online)
                                IconButton(
                                  icon: const Icon(Icons.refresh),
                                  onPressed: refresh,
                                  tooltip: 'Refresh',
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: grid
                        ? SliverGrid.builder(
                            gridDelegate: responsiveCardGridDelegate(
                              availableWidth: constraints.maxWidth - 32,
                              maxCrossAxisExtent: 560,
                              mainAxisExtent: 128,
                            ),
                            itemCount: entries.length,
                            itemBuilder: (_, i) => _GameCard(entry: entries[i]),
                          )
                        : SliverList.separated(
                            itemCount: entries.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) => _GameCard(entry: entries[i]),
                          ),
                  ),
                ],
                const SliverToBoxAdapter(child: KeepLocalGamesCard()),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StartGame extends ConsumerWidget {
  const _StartGame({required this.loading, required this.onRetry});

  final bool loading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(appConfigProvider).branding;
    final username = ref.watch(currentUserProfileProvider).value?.username;
    final theme = Theme.of(context);
    return ConstrainedContentPane(
      maxWidth: 400,
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (brand.homeIllustrationBuilder case final illustration?)
              BrandMark(illustration, size: 132, width: 280)
            else if (brand.logoBuilder case final logo?)
              BrandMark(logo, size: 72)
            else
              Icon(
                Icons.sports_esports_outlined,
                size: 64,
                color: theme.colorScheme.primary,
              ),
            const SizedBox(height: 16),
            Text(
              username == null ? 'Start a game' : 'Welcome, @$username',
              style: theme.textTheme.titleLargeEmphasized,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            const _GameActions(stacked: true),
            if (ref.watch(currentGameModuleProvider).tutorialPages.isNotEmpty)
              TextButton.icon(
                onPressed: () => context.push('/tutorial'),
                icon: const Icon(Icons.school_outlined),
                label: const Text('Learn to play'),
              ),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                child: const Text('Retry loading games'),
              )
            else if (loading)
              const BusyIndicator(),
          ],
        ),
      ),
    );
  }
}

class _GameActions extends ConsumerWidget {
  const _GameActions({required this.stacked});

  final bool stacked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(isOfflineProvider);
    final solo = offline
        ? ref.watch(localPlayAvailableProvider)
        : ref.watch(soloPlayAvailableProvider);
    final actions = [
      FilledButton.icon(
        onPressed: offline
            ? null
            : () => showDialog<void>(
                context: context,
                builder: (_) => const NewGameDialog(),
              ),
        icon: const Icon(Icons.add),
        label: const Text('New Game'),
      ),
      if (solo)
        FilledButton.tonalIcon(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => const PlayVsBotDialog(),
          ),
          icon: const Icon(Icons.smart_toy_outlined),
          label: stacked
              ? const Text('New Solo Game')
              : const Text('Solo', semanticsLabel: 'New Solo Game'),
        ),
      OutlinedButton.icon(
        onPressed: offline ? null : () => context.go('/lobby'),
        icon: const Icon(Icons.search),
        label: stacked
            ? const Text('Browse Lobby')
            : const Text('Lobby', semanticsLabel: 'Browse Lobby'),
      ),
      OutlinedButton.icon(
        onPressed: offline
            ? null
            : () => showDialog<void>(
                context: context,
                builder: (_) => const _JoinCodeDialog(),
              ),
        icon: const Icon(Icons.login),
        label: stacked
            ? const Text('Join via Code')
            : const Text('Join', semanticsLabel: 'Join via Code'),
      ),
    ];
    return stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: actions,
          )
        : Wrap(spacing: 8, runSpacing: 4, children: actions);
  }
}

/// Dialog prompting for a 6-character invite code.
///
/// Stateful so the [TextEditingController] is disposed with the dialog.
class _JoinCodeDialog extends StatefulWidget {
  const _JoinCodeDialog();

  @override
  State<_JoinCodeDialog> createState() => _JoinCodeDialogState();
}

class _JoinCodeDialogState extends State<_JoinCodeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _join() {
    if (!_formKey.currentState!.validate()) return;
    final code = _controller.text.trim().toUpperCase();
    // Capture the router before popping; this State's context is being
    // removed from the tree once the dialog closes.
    final router = GoRouter.of(context);
    Navigator.pop(context);
    router.pushNamed('join', pathParameters: {'code': code});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Join Private Game'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Invite code',
            hintText: '6 characters',
            border: OutlineInputBorder(),
          ),
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.done,
          maxLength: 6,
          autocorrect: false,
          enableSuggestions: false,
          validator: (value) => value?.trim().length == 6
              ? null
              : 'Enter the complete 6-character code',
          onFieldSubmitted: (_) => _join(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _join, child: const Text('Join')),
      ],
    );
  }
}

/// Card for a single game.
class _GameCard extends ConsumerWidget {
  const _GameCard({required this.entry});

  final GameSummary entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final semanticColors = AppSemanticColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final game = entry;

    // Null pendingPlayers = the game has not started yet.
    final myUserId = ref.watch(currentUserIdProvider);
    final mySeat = game.participants
        .where((p) => p.userId == myUserId)
        .map((p) => p.playerIndex)
        .firstOrNull;
    final isMyTurn = mySeat == null
        ? null
        : game.pendingPlayers?.contains(mySeat);
    final turnColor = isMyTurn == true
        ? colorScheme.primary
        : colorScheme.onSurfaceVariant;

    // Identities come from the row's own roster and the replica, the same way
    // the lobby card resolves them. A list must never reach for a game's
    // SESSION: that is a live subscription, and on a screen of cards it would
    // open one socket per card for nothing but an avatar.
    final avatars = <AvatarEntry>[];
    for (final seat in game.participants) {
      if (seat.userId == null && seat.botId == null) continue;
      final info = ref.watch(
        seatIdentityProvider(userId: seat.userId, botId: seat.botId),
      );
      if (info.value case final value?) {
        avatars.add((
          avatarUrl: value.avatarUrl,
          isBot: seat.type == SeatTypeEnum.bot,
        ));
      }
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => GoRouter.of(context).openGame(game.id),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              if (avatars.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: OverlappingAvatars(players: avatars, radius: 18),
                )
              else
                Container(
                  width: 48,
                  height: 48,
                  margin: const EdgeInsets.only(right: 16),
                  decoration: BoxDecoration(
                    color: game.status.containerColor(
                      colorScheme,
                      semanticColors: semanticColors,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    game.status.icon,
                    color: game.status.onContainerColor(
                      colorScheme,
                      semanticColors: semanticColors,
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Game #${game.id.substring(0, 8)}',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${game.status.name} • ${gameTimingLabel(game)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (isMyTurn != null) ...[
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 4,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            isMyTurn ? '• Your turn' : '• Waiting',
                            style:
                                (isMyTurn
                                        ? textTheme.bodySmallEmphasized
                                        : textTheme.bodySmall)
                                    ?.copyWith(color: turnColor),
                          ),
                          if (isMyTurn && game.turnDeadline != null) ...[
                            TurnCountdown(deadline: game.turnDeadline!),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// When the account last synced, ticking so the label stays true.
///
/// Neutral whatever its age: the list is the device's own copy and stays
/// usable however old it is, so staleness is information rather than an error.
class _SyncedAgoLabel extends ConsumerStatefulWidget {
  const _SyncedAgoLabel();

  @override
  ConsumerState<_SyncedAgoLabel> createState() => _SyncedAgoLabelState();
}

class _SyncedAgoLabelState extends ConsumerState<_SyncedAgoLabel> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final syncing = ref.watch(syncCoordinatorProvider).running;
    final syncedAt = ref.watch(accountHistoryProvider).value?.lastSyncedAt;
    return Text(
      syncing ? 'Updating…' : _label(syncedAt),
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }

  String _label(DateTime? syncedAt) {
    if (syncedAt == null) return 'Not updated yet';
    final elapsed = DateTime.now().toUtc().difference(syncedAt);
    if (elapsed.inMinutes < 1) return 'Updated just now';
    if (elapsed.inHours < 1) return 'Updated ${elapsed.inMinutes}m ago';
    if (elapsed.inDays < 1) return 'Updated ${elapsed.inHours}h ago';
    return 'Updated ${elapsed.inDays}d ago';
  }
}
