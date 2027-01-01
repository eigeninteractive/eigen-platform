import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:eigen_client/runtime.dart';
import 'package:test/test.dart';

void main() {
  test(
    'upgrading a v1 replica preserves a game with an unsynced move',
    () async {
      // SQLite DDL exported from drift_schema_v1.json with drift_dev.
      final schema = await File('test/replica/replica_v1.sql').readAsString();
      final db = ReplicaDatabase(
        NativeDatabase.memory(
          setup: (sqlite) {
            sqlite.execute(schema);
            sqlite.execute('''
        PRAGMA user_version = 1;
        INSERT INTO games (account_id,id,seq,status,access,origin,schema_version,config,rated,min_players,max_players,short_code,created_at,updated_at)
          VALUES ('a','g',2,'active','private','local',1,'{}',0,2,2,'ABC123',1,2);
        INSERT INTO local_games VALUES ('a','g','seed',1,0,0);
        INSERT INTO transitions VALUES
          ('a','g',0,'{"count":0}',NULL,'[0]'),
          ('a','g',1,'{"count":1}','{"add":1}','[1]');
        INSERT INTO frames (account_id,game_id,version,data,pending_players)
          VALUES ('a','g',1,'{"count":1}','[1]');
      ''');
          },
        ),
      );
      addTearDown(db.close);
      expect((await db.select(db.games).getSingle()).schemaVersion, 1);
      expect((await db.select(db.localGames).getSingle()).syncedVersion, 0);
      final move = await (db.select(
        db.transitions,
      )..where((t) => t.version.equals(1))).getSingle();
      expect(move.action, {'add': 1});
      expect(move.pending, [1]);
      expect(move.optional, isEmpty);
      final frame = await db.select(db.frames).getSingle();
      expect(frame.canReact, isFalse);
      expect(frame.turnStartedAt, isNull);
      await db.validateDatabaseSchema();
    },
  );
}
