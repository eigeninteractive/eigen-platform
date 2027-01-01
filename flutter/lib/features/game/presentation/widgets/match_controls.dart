import 'package:material_ui/material_ui.dart';

/// The replay position and the commands available at that position.
/// A forward step can animate. Seeking in either direction snaps.
typedef ReplayPosition = ({
  int index,
  int count,
  VoidCallback? previous,
  VoidCallback? next,
  ValueChanged<int> seek,
});

/// Commands supplied by the shell to the current board. Absent commands are
/// unavailable. For example, a replay has a cursor and cannot be forfeited.
class MatchControls extends InheritedWidget {
  const MatchControls({
    super.key,
    required this.onBack,
    required this.rulesBuilder,
    this.settingsBuilder,
    this.onForfeit,
    this.onWatchReplay,
    this.onShareReplay,
    this.onRefresh,
    this.replay,
    this.clock,
    required super.child,
  });

  /// Leave the screen without changing the match.
  final VoidCallback onBack;
  final WidgetBuilder rulesBuilder;
  final WidgetBuilder? settingsBuilder;

  /// Request confirmation and resign only if the match is still active.
  final VoidCallback? onForfeit;
  final VoidCallback? onWatchReplay;
  final VoidCallback? onShareReplay;
  final VoidCallback? onRefresh;
  final ReplayPosition? replay;

  /// The default live clock or player banks. Omitted for untimed play.
  final Widget? clock;

  static MatchControls of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MatchControls>()!;

  @override
  bool updateShouldNotify(MatchControls oldWidget) =>
      oldWidget.onBack != onBack ||
      oldWidget.rulesBuilder != rulesBuilder ||
      oldWidget.settingsBuilder != settingsBuilder ||
      oldWidget.onForfeit != onForfeit ||
      oldWidget.onWatchReplay != onWatchReplay ||
      oldWidget.onShareReplay != onShareReplay ||
      oldWidget.onRefresh != onRefresh ||
      oldWidget.replay != replay ||
      oldWidget.clock != clock;
}

/// A default match layout. The shell already provides the route, safe area
/// and background. The child has bounded space and owns its gestures.
class MatchScaffold extends StatelessWidget {
  const MatchScaffold({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final controls = MatchControls.of(context);
    return Column(
      children: [
        Row(
          children: [
            const MatchBackButton(),
            Expanded(
              child: Center(
                child: controls.replay != null
                    ? Text(
                        'Replay',
                        style: Theme.of(context).textTheme.titleLarge,
                      )
                    : controls.clock,
              ),
            ),
            const MatchMenuButton(),
          ],
        ),
        Expanded(child: child),
        if (controls.replay != null) const ReplayControls(),
        if (controls.onWatchReplay case final watch?)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: FilledButton.tonalIcon(
              onPressed: watch,
              icon: const Icon(Icons.play_circle_outline),
              label: const Text('Watch replay'),
            ),
          ),
      ],
    );
  }
}

/// Return to the originating screen, including from a direct web link.
class MatchBackButton extends StatelessWidget {
  const MatchBackButton({super.key});

  @override
  Widget build(BuildContext context) =>
      BackButton(onPressed: MatchControls.of(context).onBack);
}

/// Game help and settings stay in the current route. Opening a sheet never
/// replaces the board or pauses the match.
class MatchMenuButton extends StatelessWidget {
  const MatchMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final controls = MatchControls.of(context);
    return MenuAnchor(
      builder: (context, controller, _) => IconButton(
        tooltip: 'Match menu',
        icon: const Icon(Icons.more_vert),
        onPressed: controller.isOpen
            ? controller.close
            : () => controller.open(),
      ),
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(Icons.menu_book_outlined),
          onPressed: () =>
              _sheet(context, 'How to play', controls.rulesBuilder),
          child: const Text('How to play'),
        ),
        if (controls.settingsBuilder case final settings?)
          MenuItemButton(
            leadingIcon: const Icon(Icons.tune),
            onPressed: () => _sheet(context, 'Gameplay', settings),
            child: const Text('Gameplay settings'),
          ),
        if (controls.onRefresh case final refresh?)
          MenuItemButton(
            leadingIcon: const Icon(Icons.refresh),
            onPressed: refresh,
            child: const Text('Refresh'),
          ),
        if (controls.onShareReplay case final share?)
          MenuItemButton(
            leadingIcon: const Icon(Icons.share_outlined),
            onPressed: share,
            child: const Text('Share replay'),
          ),
        if (controls.onForfeit case final forfeit?)
          MenuItemButton(
            leadingIcon: const Icon(Icons.flag_outlined),
            onPressed: forfeit,
            child: const Text('Forfeit…'),
          ),
      ],
    );
  }

  void _sheet(BuildContext context, String title, WidgetBuilder content) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const CloseButton(),
                ],
              ),
              content(context),
            ],
          ),
        ),
      ),
    );
  }
}

/// Place the standard timeline anywhere in a custom replay layout.
class ReplayControls extends StatelessWidget {
  const ReplayControls({super.key});

  @override
  Widget build(BuildContext context) {
    final replay = MatchControls.of(context).replay;
    if (replay == null) return const SizedBox.shrink();
    final last = replay.count - 1;
    final label = replay.index == 0 ? 'Start' : 'Step ${replay.index} of $last';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        if (last > 0)
          Row(
            children: [
              IconButton(
                onPressed: replay.previous,
                icon: const Icon(Icons.skip_previous),
                tooltip: 'Previous step',
              ),
              Expanded(
                child: Slider(
                  value: replay.index.toDouble(),
                  max: last.toDouble(),
                  divisions: last,
                  label: label,
                  semanticFormatterCallback: (value) =>
                      value == 0 ? 'Start' : 'Step ${value.round()} of $last',
                  onChanged: (v) => replay.seek(v.round()),
                ),
              ),
              IconButton(
                onPressed: replay.next,
                icon: const Icon(Icons.skip_next),
                tooltip: 'Next step',
              ),
            ],
          ),
      ],
    );
  }
}
