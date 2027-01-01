import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:eigen_client/runtime.dart';
import 'package:test/test.dart';

void main() {
  test('a fresh replica matches the declared schema', () async {
    final db = ReplicaDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.validateDatabaseSchema();
  });
}
