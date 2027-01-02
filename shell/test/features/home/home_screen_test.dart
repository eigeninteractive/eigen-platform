import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/features/home/presentation/screens/home_screen.dart';
import 'package:eigen_shell/features/profile/providers/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';

class _Module extends SampleModule {
  @override
  List<TutorialPage> get tutorialPages => [
    TutorialPage((context, _) => const Text('Welcome')),
  ];
}

Widget _art(BuildContext context) => const Icon(Icons.pets);

class _StorageOffer extends KeepLocalGames {
  @override
  Future<bool> build() async => true;
}

void main() {
  testWidgets(
    'Home actions and storage prompt remain reachable with large text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentGameModuleProvider.overrideWithValue(_Module()),
            appConfigProvider.overrideWithValue(
              const AppConfig(
                branding: Branding(
                  appName: 'Example',
                  homeIllustrationBuilder: _art,
                ),
                engine: EngineConfig(apiBaseUrl: 'https://example.org'),
              ),
            ),
            activeGamesProvider.overrideWith((_) => Stream.value([])),
            currentUserProfileProvider.overrideWith(
              (_) => const Stream.empty(),
            ),
            isOfflineProvider.overrideWithValue(false),
            soloPlayAvailableProvider.overrideWithValue(true),
            keepLocalGamesProvider.overrideWith(_StorageOffer.new),
          ],
          child: MaterialApp(
            home: Scaffold(
              appBar: AppBar(title: const Text('Example')),
              body: const MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(1.6)),
                child: HomeScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in [
        'New Game',
        'New Solo Game',
        'Browse Lobby',
        'Join via Code',
        'Learn to play',
      ]) {
        final button = find.text(label);
        await tester.scrollUntilVisible(button, 160);
        await tester.pumpAndSettle();
        expect(button.hitTestable(), findsOneWidget);
      }
      await tester.scrollUntilVisible(find.text('Keep them'), 160);
      await tester.pumpAndSettle();
      expect(find.text('Keep them').hitTestable(), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Join via Code'), -160);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Join via Code'));
      await tester.pumpAndSettle();
      expect(find.text('Join Private Game'), findsOneWidget);
    },
  );
}
