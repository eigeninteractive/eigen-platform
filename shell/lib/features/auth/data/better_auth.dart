import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'google_native.dart' if (dart.library.js_interop) 'google_web.dart';

/// The Worker verifies identities. Only native clients receive a bearer.
/// The first auth listeners share one restoration after the app has started.
final class BetterAuth implements AuthGateway {
  BetterAuth(EngineConfig config)
    : _google = config.googleClientId,
      _http = Dio(
        BaseOptions(
          baseUrl: config.apiBaseUrl,
          connectTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 15),
          extra: const {'withCredentials': true},
          headers: {if (!kIsWeb) 'X-Eigen-Client': 'native'},
        ),
      );

  final Dio _http;
  final String _google;
  final _storage = const FlutterSecureStorage();
  final _preferences = kIsWeb ? SharedPreferencesAsync() : null;
  final _changes = StreamController<AuthStateChange>.broadcast();
  late final Future<void> _initial = _restore();
  String? _token;
  // A pending switch uses an HttpOnly cookie on web (empty body) or a
  // short-lived proof on native. Null means there is no switch to confirm.
  Map<String, String>? _pendingSwitch;
  String get _key => 'eigen.auth.${_http.options.baseUrl}';
  int _revision = 0;

  @override
  AuthUser? currentUser;

  Future<void> _restore() async {
    // Read the bearer and its owner together. A crash between two writes must
    // never reopen the previous player's replica under a new credential.
    String? stored;
    if (kIsWeb) {
      try {
        stored = await _preferences!.getString(_key);
      } on Object {
        // A browser may deny local storage while still accepting cookies.
      }
    } else {
      stored = await _storage.read(key: _key);
    }
    Map<String, dynamic>? cached;
    if (stored != null) {
      try {
        final value = jsonDecode(stored);
        if (value is Map<String, dynamic> &&
            value['id'] is String &&
            value['id'] != '' &&
            value['isAnonymous'] is bool &&
            (kIsWeb || (value['token'] is String && value['token'] != ''))) {
          cached = value;
          if (!kIsWeb) _token = value['token'] as String;
        }
      } on FormatException {
        // A malformed local record cannot establish an identity.
      }
    }
    if (cached == null) {
      // A browser cookie may outlive the local metadata. Check it in the
      // background without holding up the sign-in screen on first launch.
      if (kIsWeb) unawaited(_validate(null));
      return;
    }
    await _validate(_user(cached));
  }

  Future<void> _validate(AuthUser? cached) async {
    try {
      await refreshSession();
    } on DioException catch (error) {
      // Only a transport failure can reopen an offline replica.
      if (error.response == null && cached != null) currentUser = cached;
    }
  }

  static AuthUser _user(Map<String, dynamic> value) => AuthUser(
    id: value['id'] as String,
    isAnonymous: value['isAnonymous'] as bool,
  );

  Future<String?> accessToken() async => _token;

  @override
  Stream<AuthStateChange> get authStateChanges async* {
    await _initial;
    yield AuthStateChange(
      event: currentUser == null ? AuthEvent.signedOut : AuthEvent.signedIn,
      user: currentUser,
    );
    yield* _changes.stream;
  }

  Future<Map<String, dynamic>> _request(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    try {
      final result = await _http.request<Map<String, dynamic>>(
        '/api/auth/$path',
        data: body,
        options: Options(
          method: body == null ? 'GET' : 'POST',
          contentType: Headers.jsonContentType,
          receiveTimeout: body == null ? const Duration(seconds: 5) : null,
          headers: {
            if (_token != null) 'Authorization': 'Bearer $_token',
            if (body != null) 'X-Eigen-Player': currentUser?.id ?? 'signed-out',
          },
        ),
      );
      return result.data!;
    } on DioException catch (error) {
      if (body != null && error.response?.statusCode == 409) {
        // Another tab changed the active account. Never replay this action.
        await refreshSession();
      }
      rethrow;
    }
  }

  @override
  Future<void> refreshSession() => _refreshSession();

  Future<void> _refreshSession({bool afterGoogle = false}) async {
    final revision = ++_revision;
    final data = await _request('session');
    if (revision != _revision) return;
    // Only an explicit browser sign-in can start a switch. A background
    // refresh must never bring back a dismissed confirmation.
    if (kIsWeb && (afterGoogle || data['switching'] != true)) {
      _pendingSwitch = data['switching'] == true ? const {} : null;
    }
    await _apply(data['user'] as Map<String, dynamic>?, _token);
  }

  Future<void> _apply(Map<String, dynamic>? user, String? token) async {
    final revision = ++_revision;
    final previous = currentUser;
    final next = user == null ? null : _user(user);
    final snapshot = next == null
        ? null
        : jsonEncode({
            'id': next.id,
            'isAnonymous': next.isAnonymous,
            if (!kIsWeb) 'token': token,
          });
    if (kIsWeb) {
      await _cacheWebUser(snapshot);
    } else {
      await _storage.write(key: _key, value: snapshot);
    }
    if (revision != _revision) return;
    if (previous?.id != next?.id || next?.isAnonymous != true) {
      _pendingSwitch = null;
    }
    _token = next == null ? null : token;
    currentUser = next;
    _changes.add(
      AuthStateChange(
        user: next,
        event: next == null
            ? AuthEvent.signedOut
            : previous?.id == next.id
            ? AuthEvent.userUpdated
            : AuthEvent.signedIn,
      ),
    );
  }

  // The cookie owns the web session. This cache only enables offline startup.
  Future<void> _cacheWebUser(String? snapshot) async {
    if (snapshot != null) {
      try {
        await _preferences!.setString(_key, snapshot);
        return;
      } on Object {
        // Quota failures can leave a previous player's snapshot behind.
      }
    }
    try {
      await _preferences!.remove(_key);
    } on Object {
      // Storage is unavailable even for removal.
    }
  }

  Future<void> _acceptSession(Map<String, dynamic> result) => _apply(
    result['user'] as Map<String, dynamic>,
    kIsWeb ? null : result['token'] as String,
  );

  Future<AuthSignInResult> _finish(Map<String, dynamic> result) async {
    if (result['switching'] == true) {
      _pendingSwitch = {if (!kIsWeb) 'pending': result['pending'] as String};
      return AuthSignInResult.existingAccount;
    }
    await _acceptSession(result);
    return AuthSignInResult.signedIn;
  }

  @override
  Future<void> signInAnonymously() async {
    await _acceptSession(await _request('guest', {}));
  }

  @override
  Future<void> sendCode(String email) async {
    await _request('send', {'email': email});
  }

  @override
  Future<AuthSignInResult> verifyCode(String email, String code) async =>
      _finish(await _request('email', {'email': email, 'otp': code}));

  @override
  Future<AuthSignInResult> signInWithGoogle() async {
    final result = await googleSignIn(
      _google,
      (body) => _request('google', body),
    );
    if (result == null) return AuthSignInResult.cancelled;
    if (!kIsWeb) return _finish(result);
    await _refreshSession(afterGoogle: true);
    if (_pendingSwitch != null) return AuthSignInResult.existingAccount;
    return currentUser?.isAnonymous == false
        ? AuthSignInResult.signedIn
        : AuthSignInResult.cancelled;
  }

  @override
  Future<void> switchToExistingAccount() async {
    final pending = _pendingSwitch;
    if (pending == null || currentUser?.isAnonymous != true) {
      throw StateError('No existing account switch is pending.');
    }
    _pendingSwitch = null;
    await _acceptSession(await _request('switch', pending));
  }

  @override
  void cancelExistingAccountSwitch() {
    final pending = _pendingSwitch;
    _pendingSwitch = null;
    // The active session is unchanged even if the cleanup request is lost.
    if (pending != null) _request('cancel', pending).ignore();
  }

  @override
  Future<void> signOut() async {
    await _request('sign-out', _pendingSwitch ?? const {});
    await _apply(null, null);
  }
}
