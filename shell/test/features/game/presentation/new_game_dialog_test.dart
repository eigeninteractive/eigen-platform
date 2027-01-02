import 'dart:async';

import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/features/game/presentation/widgets/new_game_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

class _Games extends Fake implements GameRepository {
  final ids = <String>[];
  final request = Completer<Created>();

  @override
  Future<Created> createGame({
    required String creationId,
    required GameAccess access,
    required int schemaVersion,
    required Object config,
    required int minPlayers,
    required int maxPlayers,
    bool? rated,
    int? turnSeconds,
    int? budgetSeconds,
    int? incrementSeconds,
  }) {
    ids.add(creationId);
    return request.future;
  }
}

void main() {
  testWidgets('a pending creation keeps its settings and retry identity', (
    tester,
  ) async {
    final games = _Games();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentGameModuleProvider.overrideWithValue(const SampleModule()),
          isAnonymousProvider.overrideWithValue(false),
          gameRepositoryProvider.overrideWithValue(games),
        ],
        child: const MaterialApp(home: Scaffold(body: NewGameDialog())),
      ),
    );
    await tester.tap(find.text('Create'));
    await tester.pump();
    await tester.tap(find.text('Rated'), warnIfMissed: false);
    await tester.pump();
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
    games.request.completeError(TimeoutException('lost response'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(games.ids, [games.ids.first, games.ids.first]);
  });

  testWidgets('remains scrollable on a compact, large-text viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentGameModuleProvider.overrideWithValue(const SampleModule()),
          isAnonymousProvider.overrideWithValue(false),
        ],
        child: MaterialApp(
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: 2,
            maxScaleFactor: 2,
            child: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => const NewGameDialog(),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('New Game'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
