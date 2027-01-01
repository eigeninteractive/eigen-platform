@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:eigen_client/runtime.dart';
import 'package:test/test.dart';

import '../replica/wire_fixtures.dart';

void main() {
  test(
    'a new event kind and additive fields do not interrupt session delivery',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        final socket = await WebSocketTransformer.upgrade(request);
        socket.add(jsonEncode({'type': 'future-event'}));
        socket.add(
          jsonEncode({
            ...sessionJson(seq: 2, status: 'future-status'),
            'newField': true,
          }),
        );
        socket.add(jsonEncode(sessionJson(seq: 3, version: 1)));
        await socket.close();
      });
      final feed = GameSocket(
        baseUrl: 'http://127.0.0.1:${server.port}',
        ticketProvider: (_) async => 'test',
      );
      final sessions = await feed.connect('g').take(2).toList();
      expect(sessions.first.status, GameStatus.unknownDefaultOpenApi);
      expect(sessions.last.seq, 3);
      expect(sessions.last.frame?.version, 1);
    },
  );
}
