import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/features/game/presentation/widgets/play_vs_bot_dialog.dart';
import 'package:eigen_shell/src/features/game/presentation/widgets/timing_selector.dart';
import 'package:eigen_shell/src/features/store/providers/store_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/container.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/replica.dart';

/// A module whose game can be played on the device, in an untimed mode.
class _LocalModule extends SampleModule {
  const _LocalModule();

  @override
  Map<int, GameRules> get versions => const {1: _LocalRules()};
}

class _LocalRules extends LocalSampleRules {
  const _LocalRules();

  @override
  Map<String, TimingModeConfig> timingOptions(SampleConfig config) => const {
    'Untimed': UntimedConfig(),
    'Rapid': PerActionConfig(maxSeconds: 60),
  };
}

class _Practice extends SampleConfig {
  const _Practice();
}

class _VariantRules extends LocalSampleRules {
  const _VariantRules();

  @override
  Map<String, TimingModeConfig> timingOptions(SampleConfig config) =>
      config is _Practice
      ? super.timingOptions(config)
      : const {'Rapid': PerActionConfig(maxSeconds: 60)};

  @override
  bool botSeatable(BotSeatableArgs<SampleConfig> args) =>
      args.gameConfig is _Practice;

  @override
  Widget buildCreationConfig(
    BuildContext context,
    SampleConfig config,
    ValueChanged<SampleConfig> onChanged,
  ) => TextButton(
    onPressed: () => onChanged(const _Practice()),
    child: const Text('Practice'),
  );
}

class _VariantModule extends SampleModule {
  const _VariantModule();

  @override
  Map<int, GameRules> get versions => const {1: _VariantRules()};
}

class _FourSeats extends _SchemaTwoModule {
  const _FourSeats();

  @override
  Map<int, GameRules> get versions => const {
    1: SampleRules(),
    2: _RapidRules(4),
  };
}

class _SchemaTwoModule extends SampleModule {
  const _SchemaTwoModule();

  @override
  Map<int, GameRules> get versions => const {
    1: SampleRules(),
    2: _RapidRules(2),
  };
}

class _RapidRules extends SampleRules {
  const _RapidRules(this.count);
  final int count;

  @override
  PlayerLimits playerLimits(SampleConfig config) =>
      PlayerLimits(minPlayers: count, maxPlayers: count);

  @override
  Map<String, TimingModeConfig> timingOptions(SampleConfig config) => const {
    'Rapid': PerActionConfig(maxSeconds: 60),
  };
}

Bot _bot(
  String id,
  int schemaVersion, {
  BotType type = BotType.engine,
  String tier = 'standard',
}) => Bot(
  id: id,
  username: id,
  displayName: '$id bot',
  avatarUrl: null,
  schemaVersion: schemaVersion,
  type: type,
  ratedEligible: true,
  config: const <String, dynamic>{},
  tier: tier,
);

AccessSnapshot _access(List<AccessCapability> permissions) => AccessSnapshot(
  entitlements: const [],
  permissions: permissions,
  content: const [],
  limits: const [],
);

void main() {
  test('config changes preserve a valid clock or select a remaining band', () {
    final initial = TimingSelector.initial(const {
      'Blitz': PerActionConfig(maxSeconds: 90, presets: [60]),
    });
    final fixed = TimingSelector.initial(const {
      'Untimed': UntimedConfig(),
      'Blitz': PerActionConfig(minSeconds: 15, maxSeconds: 15),
    }, current: initial);
    expect(fixed.turnSeconds, 15);
    final changed = TimingSelector.initial(const {
      'Untimed': UntimedConfig(),
    }, current: fixed);
    expect(changed.turnSeconds, isNull);
    expect(changed.mode, 'untimed');
  });

  test('bot schema version is an inclusive capability ceiling', () {
    final bot = _bot('candidate', 2);

    expect(bot.supportsGameSchema(1), isTrue);
    expect(bot.supportsGameSchema(2), isTrue);
    expect(bot.supportsGameSchema(3), isFalse);
  });

  group('soloPlayAvailableProvider', () {
    for (final testCase in [
      (name: 'rejects an older bot', schemaVersion: 1, expected: false),
      (
        name: 'accepts an equal-capability bot',
        schemaVersion: 2,
        expected: true,
      ),
      (
        name: 'accepts a newer-capability bot',
        schemaVersion: 3,
        expected: true,
      ),
    ]) {
      test(testCase.name, () async {
        final container = makeContainer(
          overrides: [
            ...replicaTestOverrides(),
            currentGameModuleProvider.overrideWithValue(
              const _SchemaTwoModule(),
            ),
            availableBotsProvider.overrideWith(
              (ref) =>
                  Stream.value([_bot('candidate', testCase.schemaVersion)]),
            ),
          ],
        );

        // A stream provider only runs while something listens to it.
        container.listen(availableBotsProvider, (_, _) {});
        await container.read(availableBotsProvider.future);

        expect(container.read(soloPlayAvailableProvider), testCase.expected);
      });
    }
  });

  testWidgets(
    'the solo picker numbers seats after the human, including partners',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...replicaTestOverrides(),
            currentGameModuleProvider.overrideWithValue(const _FourSeats()),
            availableBotsProvider.overrideWith(
              (ref) => Stream.value([_bot('candidate', 2)]),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: PlayVsBotDialog())),
        ),
      );
      await tester.pumpAndSettle();
      for (final seat in [2, 3, 4]) {
        expect(find.text('Seat $seat'), findsWidgets);
      }
    },
  );

  testWidgets('dialog offers only bots whose capability covers the game', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...replicaTestOverrides(),
          currentGameModuleProvider.overrideWithValue(const _SchemaTwoModule()),
          availableBotsProvider.overrideWith(
            (ref) => Stream.value([
              _bot('older', 1),
              _bot('equal', 2),
              _bot('newer', 3),
            ]),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: PlayVsBotDialog())),
      ),
    );
    await tester.pumpAndSettle();

    final dropdown = tester.widget<DropdownMenu<String>>(
      find.byType(DropdownMenu<String>),
    );
    expect(
      dropdown.dropdownMenuEntries.map((entry) => entry.value),
      orderedEquals(['equal', 'newer']),
    );
  });

  testWidgets(
    'marks an opponent the account cannot seat, where the server seats it',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...replicaTestOverrides(),
            currentGameModuleProvider.overrideWithValue(
              const _SchemaTwoModule(),
            ),
            availableBotsProvider.overrideWith(
              (ref) => Stream.value([
                _bot('standard', 2),
                _bot('gold', 2, tier: 'gold'),
                _bot('silver', 2, tier: 'silver'),
              ]),
            ),
            storeAvailableProvider.overrideWithValue(true),
            // The default tier and gold. A grant covers only the tier it names, so
            // silver stays locked however much else is granted.
            storeAccessProvider.overrideWith(
              (ref) async => _access([
                AccessCapability(
                  kind: AccessCapabilityKindEnum.botPeriodUse,
                  tier: 'standard',
                ),
                AccessCapability(
                  kind: AccessCapabilityKindEnum.botPeriodUse,
                  tier: 'gold',
                ),
              ]),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: PlayVsBotDialog())),
        ),
      );
      await tester.pumpAndSettle();

      final dropdown = tester.widget<DropdownMenu<String>>(
        find.byType(DropdownMenu<String>),
      );
      expect(
        {
          for (final entry in dropdown.dropdownMenuEntries)
            if (entry.trailingIcon != null) entry.value,
        },
        {'silver'},
      );
    },
  );

  testWidgets(
    'never marks an opponent in an untimed game, which is not priced',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...replicaTestOverrides(),
            currentGameModuleProvider.overrideWithValue(const _LocalModule()),
            availableBotsProvider.overrideWith(
              (ref) => Stream.value([_bot('sample-bot', 1, tier: 'gold')]),
            ),
            storeAvailableProvider.overrideWithValue(true),
            storeAccessProvider.overrideWith((ref) async => _access(const [])),
          ],
          child: const MaterialApp(home: Scaffold(body: PlayVsBotDialog())),
        ),
      );
      await tester.pumpAndSettle();

      final dropdown = tester.widget<DropdownMenu<String>>(
        find.byType(DropdownMenu<String>),
      );
      expect(dropdown.dropdownMenuEntries.map((entry) => entry.value), [
        'sample-bot',
      ]);
      expect(dropdown.dropdownMenuEntries.single.trailingIcon, isNull);
    },
  );

  group('offline play', () {
    testWidgets(
      'solo setup can switch from a timed default to local practice',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...replicaTestOverrides(),
              currentGameModuleProvider.overrideWithValue(
                const _VariantModule(),
              ),
              isOfflineProvider.overrideWithValue(true),
              availableBotsProvider.overrideWith(
                (ref) =>
                    Stream.value([_bot('sample-bot', 1, type: BotType.local)]),
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: PlayVsBotDialog())),
          ),
        );
        await tester.pumpAndSettle();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(PlayVsBotDialog)),
        );
        expect(container.read(localPlayAvailableProvider), isTrue);
        expect(container.read(soloPlayAvailableProvider), isTrue);
        FilledButton play() =>
            tester.widget(find.widgetWithText(FilledButton, 'Play'));
        expect(play().onPressed, isNull);
        await tester.tap(find.text('Practice'));
        await tester.pumpAndSettle();
        expect(play().onPressed, isNotNull);
      },
    );

    test(
      'is available when an untimed mode has a bot this build can run',
      () async {
        final container = makeContainer(
          overrides: [
            ...replicaTestOverrides(),
            currentGameModuleProvider.overrideWithValue(const _LocalModule()),
            availableBotsProvider.overrideWith(
              (ref) => Stream.value([_bot('sample-bot', 1)]),
            ),
          ],
        );
        // A stream provider only runs while something listens to it.
        container.listen(availableBotsProvider, (_, _) {});
        await container.read(availableBotsProvider.future);

        expect(container.read(localPlayAvailableProvider), isTrue);
        // The solo entry opens for either arm, so this is enough on its own.
        expect(container.read(soloPlayAvailableProvider), isTrue);
      },
    );

    test('is unavailable when no bot has a brain in this build', () async {
      final container = makeContainer(
        overrides: [
          ...replicaTestOverrides(),
          currentGameModuleProvider.overrideWithValue(const _LocalModule()),
          availableBotsProvider.overrideWith(
            // A registry row this build ships no brain for.
            (ref) => Stream.value([_bot('server-only', 1)]),
          ),
        ],
      );
      // A stream provider only runs while something listens to it.
      container.listen(availableBotsProvider, (_, _) {});
      await container.read(availableBotsProvider.future);

      expect(container.read(localPlayAvailableProvider), isFalse);
    });

    test('is unavailable when the game ships no local unit', () async {
      final container = makeContainer(
        overrides: [
          ...replicaTestOverrides(),
          currentGameModuleProvider.overrideWithValue(const SampleModule()),
          availableBotsProvider.overrideWith(
            (ref) => Stream.value([_bot('sample-bot', 1)]),
          ),
        ],
      );
      // A stream provider only runs while something listens to it.
      container.listen(availableBotsProvider, (_, _) {});
      await container.read(availableBotsProvider.future);

      expect(container.read(localPlayAvailableProvider), isFalse);
    });

    testWidgets('untimed offers only bots this build can run, timed only '
        'bots the server can dispatch', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...replicaTestOverrides(),
            currentGameModuleProvider.overrideWithValue(const _LocalModule()),
            availableBotsProvider.overrideWith(
              (ref) => Stream.value([
                _bot('sample-bot', 1),
                _bot('server-only', 1),
                _bot('device-only', 1, type: BotType.local),
              ]),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: PlayVsBotDialog())),
        ),
      );
      await tester.pumpAndSettle();

      // The picker opens untimed, because that arm has an opponent: only the
      // bot whose username this build ships a brain for.
      DropdownMenu<String> dropdown() => tester.widget<DropdownMenu<String>>(
        find.byType(DropdownMenu<String>),
      );
      expect(
        dropdown().dropdownMenuEntries.map((entry) => entry.value),
        orderedEquals(['sample-bot']),
      );

      // Switching to a timed mode moves the game to the server, where the
      // device-only bot cannot be dispatched and the others can.
      await tester.tap(find.text('Rapid'));
      await tester.pumpAndSettle();
      expect(
        dropdown().dropdownMenuEntries.map((entry) => entry.value),
        orderedEquals(['sample-bot', 'server-only']),
      );
    });
  });
}
