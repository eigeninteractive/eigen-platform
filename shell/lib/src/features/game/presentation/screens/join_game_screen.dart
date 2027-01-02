import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:eigen_shell/src/shared/widgets/busy_indicator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eigen_shell/src/shared/widgets/refusal_snack_bar.dart';
import 'package:eigen_shell/src/core/navigation/game_navigation.dart';
import 'package:go_router/go_router.dart';
import 'package:eigen_flutter/shell_support.dart';

/// One explicit join per invite, independent of provider retries and rebuilds.
class JoinGameScreen extends ConsumerStatefulWidget {
  const JoinGameScreen({required this.code, super.key});

  final String code;

  @override
  ConsumerState<JoinGameScreen> createState() => _JoinGameScreenState();
}

class _JoinGameScreenState extends ConsumerState<JoinGameScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(_join());
  }

  Future<void> _join() async {
    try {
      final joined = await ref
          .read(gameRepositoryProvider)
          .joinGameByCode(
            widget.code,
            clientSchemaVersion: ref
                .read(currentGameModuleProvider)
                .latestSchemaVersion,
          );
      if (!mounted) return;
      unawaited(ref.read(analyticsServiceProvider).joinByCode());
      GoRouter.of(context).openGame(joined.gameId, replaceJoin: true);
    } catch (error) {
      if (!mounted) return;
      showRefusal(context, ref, error);
      context.goNamed('home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const BusyIndicator(),
              const SizedBox(height: 24),
              Text(
                'Joining game…',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                widget.code,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  letterSpacing: 2,
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
