import 'package:eigen_shell/src/core/navigation/game_navigation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/core/updates/required_update_button.dart';

import 'package:eigen_shell/src/features/game/providers/replay_controller.dart';
import 'package:eigen_client/eigen_client.dart';

/// Steps through a finished game's frame history, one observation at a time.
///
/// Renders through the same [GameRules.buildContent] path as the live game
/// screen, but feeds it a historical [GameFrame] chosen by a cursor instead of
/// the live stream, and never submits actions. Stepping forward one frame keeps
/// the underlying version consecutive so the game animates the transition;
/// scrubbing or stepping back snaps.
///
/// Serves both a participant reviewing their own game and a non-participant
/// replaying a public one; the difference is only which projection the
/// `game/replay` route returned, which this screen does not need to know.
class ReplayScreen extends ConsumerWidget {
  const ReplayScreen({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final framesAsync = ref.watch(replayFramesProvider(gameId: gameId));

    return Scaffold(
      body: SafeArea(
        child: framesAsync.when(
          data: (frames) => frames.isEmpty
              ? const _ReplayMessage('This game has no frames to replay.')
              : _ReplayBody(gameId: gameId, frames: frames),
          loading: () => const _ReplayMessage('Loading replay…'),
          error: (e, _) => _ReplayMessage(humanize(e)),
        ),
      ),
    );
  }
}

/// The board + controls, shown once the frame history has loaded.
class _ReplayBody extends ConsumerWidget {
  const _ReplayBody({required this.gameId, required this.frames});

  final String gameId;
  final List<Frame> frames;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frameCount = frames.length;
    if (frames.any(
      (frame) => frame.type == FrameTypeEnum.unknownDefaultOpenApi,
    )) {
      return const _ReplayMessage(
        'This replay uses features from a newer version of the app.',
        showUpdate: true,
      );
    }
    final configAsync = ref.watch(gameConfigProvider(gameId: gameId));
    if (configAsync.error is UnsupportedGameSchemaException) {
      return const _ReplayMessage(
        'This game was created by a newer version of the app.',
        showUpdate: true,
      );
    }

    final config = configAsync.value;
    final rules = ref.watch(gameRulesProvider(gameId: gameId)).value;
    final playersAsync = ref.watch(gamePlayersProvider(gameId: gameId));
    final cursor = replayCursorProvider(gameId: gameId, frameCount: frameCount);
    final index = ref.watch(cursor);
    final previous = ref.read(cursor.notifier).previousIndex;
    final frame = ref.watch(
      replayFrameAtProvider(gameId: gameId, index: index),
    );

    if (config == null ||
        rules == null ||
        frame == null ||
        !playersAsync.hasValue) {
      return const _ReplayMessage('Loading replay…');
    }

    // The outcome (and any win chrome the game derives from it) belongs to the
    // final position, so it is only handed over on the last frame.
    final isLastFrame = index == frameCount - 1;
    final outcomes = isLastFrame
        ? ref.watch(gameOutcomesProvider(gameId: gameId))
        : const <Outcome>[];

    final controller = ref.read(cursor.notifier);
    final module = ref.watch(currentGameModuleProvider);
    return MatchControls(
      rulesBuilder: module.buildRules,
      settingsBuilder: module.settingsBuilder,
      onBack: () => GoRouter.of(context).closeGame(),
      replay: (
        index: index,
        count: frameCount,
        previous: index > 0 ? controller.previous : null,
        next: isLastFrame ? null : controller.next,
        seek: controller.jumpTo,
      ),
      child: rules.render(
        config: config,
        frame: frame,
        previous: previous == null
            ? null
            : ref.watch(replayFrameAtProvider(gameId: gameId, index: previous)),
        // Finished for every frame so the game keeps input inert; a
        // live status would re-enable the board on the actor's turn.
        gameStatus: GameStatus.finished,
        outcomes: outcomes,
        actionPending: false,
        readOnly: true,
        submit: (_) async => ActionSubmitResult.rejected,
        onInvalidAction: () {},
        playersContext: playersAsync.value!,
        isReplay: true,
      ),
    );
  }
}

/// Centered message for the empty / error / unsupported states.
class _ReplayMessage extends StatelessWidget {
  const _ReplayMessage(this.text, {this.showUpdate = false});

  final String text;
  final bool showUpdate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            BackButton(onPressed: () => GoRouter.of(context).closeGame()),
            if (showUpdate) ...[
              const SizedBox(height: 24),
              const RequiredUpdateButton(),
            ],
          ],
        ),
      ),
    );
  }
}
