import 'dart:convert';
import 'dart:io';

import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/features/auth/data/better_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/container.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test(
    'a fresh native app makes no requests until the player chooses sign-in',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final url = 'http://127.0.0.1:${server.port}';
      final calls = <String>[];
      final players = <String?>[];
      server.listen((request) async {
        final path = request.uri.pathSegments.last;
        calls.add(path);
        players.add(request.headers.value('x-eigen-player'));
        final response = request.response;
        response.headers.contentType = ContentType.json;
        response.write(
          jsonEncode(switch (path) {
            'guest' => {
              'token': 'test-session',
              'user': {'id': 'one', 'isAnonymous': true},
            },
            'email' => {
              'token': 'registered',
              'user': {'id': 'one', 'isAnonymous': false},
            },
            _ => {'user': null},
          }),
        );
        await response.close();
      });
      final auth = BetterAuth(
        EngineConfig(apiBaseUrl: url, emailOtpEnabled: true),
      );
      expect((await auth.authStateChanges.first).user, isNull);
      expect(calls, isEmpty);
      await auth.signInAnonymously();
      expect(auth.currentUser?.isAnonymous, isTrue);
      expect(
        await auth.verifyCode('a@example.org', '123456'),
        AuthSignInResult.signedIn,
      );
      expect(auth.currentUser, const AuthUser(id: 'one', isAnonymous: false));
      expect(await auth.accessToken(), 'registered');
      expect(calls, ['guest', 'email']);
      expect(players, ['signed-out', 'one']);
      await server.close(force: true);
      final saved = await const FlutterSecureStorage().read(
        key: 'eigen.auth.$url',
      );
      expect(jsonDecode(saved!), {
        'id': 'one',
        'isAnonymous': false,
        'token': 'registered',
      });
      final offline = BetterAuth(EngineConfig(apiBaseUrl: url));
      expect((await offline.authStateChanges.first).user, auth.currentUser);
      expect(offline.currentUser, auth.currentUser);
      expect(await offline.accessToken(), 'registered');
    },
  );

  test('only a confirmed guest switch sends the pending proof, once', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final auth = BetterAuth(
      EngineConfig(apiBaseUrl: 'http://127.0.0.1:${server.port}'),
    );
    final switches = <Object?>[];
    const guest = {'id': 'guest', 'isAnonymous': true};
    server.listen((request) async {
      final path = request.uri.pathSegments.last;
      if (path == 'switch') {
        switches.add(jsonDecode(await utf8.decoder.bind(request).join()));
      }
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode(switch (path) {
          'guest' => {'user': guest, 'token': 'guest-session'},
          'session' => {'user': guest, 'switching': false},
          'email' => {'switching': true, 'pending': 'proof'},
          'switch' => {
            'user': {'id': 'other', 'isAnonymous': false},
            'token': 'registered',
          },
          'cancel' => {},
          _ => throw StateError(path),
        }),
      );
      await request.response.close();
    });

    await auth.signInAnonymously();
    expect(
      await auth.verifyCode('a@example.org', '123456'),
      AuthSignInResult.existingAccount,
    );
    auth.cancelExistingAccountSwitch();
    await expectLater(auth.switchToExistingAccount(), throwsStateError);
    expect(auth.currentUser?.id, 'guest');
    expect(switches, isEmpty);

    await auth.verifyCode('a@example.org', '654321');
    await auth.refreshSession();
    await auth.switchToExistingAccount();
    expect(auth.currentUser?.id, 'other');
    await expectLater(auth.switchToExistingAccount(), throwsStateError);
    expect(switches, [
      {'pending': 'proof'},
    ]);
  });

  test(
    'a rejected session clears the credential and offline owner together',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final url = 'http://127.0.0.1:${server.port}';
      final key = 'eigen.auth.$url';
      FlutterSecureStorage.setMockInitialValues({
        key: jsonEncode({
          'id': 'old',
          'isAnonymous': false,
          'token': 'expired',
        }),
      });
      var count = 0;
      String? authorization;
      server.listen((request) async {
        count++;
        authorization = request.headers.value('authorization');
        request.response.headers.contentType = ContentType.json;
        request.response.write('{"user":null,"switching":false}');
        await request.response.close();
      });
      final auth = BetterAuth(EngineConfig(apiBaseUrl: url));
      final states = await Future.wait([
        auth.authStateChanges.first,
        auth.authStateChanges.first,
      ]);
      expect(states.every((state) => state.user == null), isTrue);
      expect(count, 1);
      await server.close(force: true);
      expect(authorization, 'Bearer expired');
      expect(auth.currentUser, isNull);
      expect(await auth.accessToken(), isNull);
      expect(await const FlutterSecureStorage().read(key: key), isNull);
    },
  );

  test(
    'session and player providers share validation of a returning account',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final url = 'http://127.0.0.1:${server.port}';
      FlutterSecureStorage.setMockInitialValues({
        'eigen.auth.$url': jsonEncode({
          'id': 'one',
          'isAnonymous': true,
          'token': 'token',
        }),
      });
      var count = 0;
      server.listen((request) async {
        count++;
        expect(request.headers.value('authorization'), 'Bearer token');
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          '{"user":{"id":"one","isAnonymous":false},"switching":false}',
        );
        await request.response.close();
      });
      final auth = BetterAuth(EngineConfig(apiBaseUrl: url));
      final container = makeContainer(
        overrides: [authServiceProvider.overrideWithValue(auth)],
      );
      container.listen(currentUserProvider, (_, _) {});
      final session = await container.read(authStateChangesProvider.future);
      expect(session.user, const AuthUser(id: 'one', isAnonymous: false));
      expect(container.read(currentUserProvider), session.user);
      expect(count, 1);
    },
  );
}
