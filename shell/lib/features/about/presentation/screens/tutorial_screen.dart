import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/shared/widgets/brand_mark.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _seen = 'tutorial.seen';

Future<bool> shouldShowTutorial() async {
  try {
    return (await SharedPreferences.getInstance()).getBool(_seen) != true;
  } on Object {
    // Browser storage access can throw a JavaScript error. Keep sign-in
    // accessible and let players start the tutorial from About.
    return false;
  }
}

class TutorialScreen extends ConsumerStatefulWidget {
  const TutorialScreen({super.key});

  @override
  ConsumerState<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends ConsumerState<TutorialScreen> {
  int _index = 0;
  final _completed = <int>{};
  bool _leaving = false;

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    try {
      final preferences = await ref.read(sharedPreferencesProvider.future);
      await preferences.setBool(_seen, true);
    } on Object {
      // Storage is best effort. Never trap a player on the introduction.
    }
    _leaving = false;
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final logo = ref.watch(appConfigProvider).branding.logoBuilder;
    final pages = ref.watch(currentGameModuleProvider).tutorialPages;
    final index = _index;
    final page = pages[index];
    final last = index == pages.length - 1;
    final ready = !page.requiresCompletion || _completed.contains(index);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          'Learn to play',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        actions: [TextButton(onPressed: _leave, child: const Text('Skip'))],
      ),
      body: SafeArea(
        child: ConstrainedContentPane(
          maxWidth: 720,
          child: Column(
            children: [
              LinearProgressIndicator(
                value: (index + 1) / pages.length,
                semanticsLabel: 'Page ${index + 1} of ${pages.length}',
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: ValueKey(index),
                  padding: const EdgeInsets.all(24),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    builder: (_, opacity, child) =>
                        Opacity(opacity: opacity, child: child),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (index == 0 && logo != null) ...[
                          BrandMark(logo, size: 64),
                          const SizedBox(height: 16),
                        ],
                        Builder(
                          builder: (context) => page.builder(context, () {
                            if (context.mounted &&
                                index == _index &&
                                !_completed.contains(index)) {
                              setState(() => _completed.add(index));
                            }
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (index > 0)
                      TextButton(
                        onPressed: () => setState(() => _index--),
                        child: const Text('Back'),
                      ),
                    Semantics(
                      liveRegion: true,
                      child: Text('${index + 1} / ${pages.length}'),
                    ),
                    FilledButton(
                      onPressed: !ready
                          ? null
                          : last
                          ? _leave
                          : () => setState(() => _index++),
                      child: Text(last ? 'Finish' : 'Next'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
