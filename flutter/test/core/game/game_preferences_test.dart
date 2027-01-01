import 'package:drift/native.dart';
import 'package:eigen_client/runtime.dart';
import 'package:eigen_flutter/eigen_flutter.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('settings and board share offline edits only within an account', (
    tester,
  ) async {
    final db = ReplicaDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final first = AccountReplica(db, 'guest');
    var active = first;
    final store = GamePreferences<bool>(
      (json) => json['hint'] as bool? ?? true,
      (value) => {'hint': value},
    );
    ValueChanged<bool>? toggle;
    final container = ProviderContainer.test(
      overrides: [
        accountReplicaProvider.overrideWith((ref) async => active),
        syncPassProvider.overrideWith((ref) async => null),
        isOfflineProvider.overrideWithValue(true),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              store.build((context, value, save) {
                toggle = save;
                return Text('setting $value');
              }),
              store.build((context, value, save) => Text('board $value')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final save = toggle!;
    save(false);
    await tester.pumpAndSettle();
    expect(find.text('setting false'), findsOneWidget);
    expect(find.text('board false'), findsOneWidget);
    expect(await first.pendingPreferences(), {'hint': false});

    active = AccountReplica(db, 'another');
    container.invalidate(accountReplicaProvider);
    await tester.pumpAndSettle();
    expect(find.text('board true'), findsOneWidget);
    save(false);
    await tester.pumpAndSettle();
    expect(await active.pendingPreferences(), isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
