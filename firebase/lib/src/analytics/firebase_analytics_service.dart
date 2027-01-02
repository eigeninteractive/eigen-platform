import 'dart:developer' as developer;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:eigen_flutter/adapters.dart';

/// Firebase Analytics implementation of [AnalyticsService].
class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService(this._analytics);

  final FirebaseAnalytics _analytics;

  // Gameplay never waits for telemetry. Handle SDK failures here so a
  // rejected event cannot surface as an uncaught application error.
  Future<void> _send(Future<void> Function() send) async {
    try {
      await send();
    } catch (error, stack) {
      developer.log(
        'Analytics delivery failed',
        name: 'eigen_firebase',
        error: error,
        stackTrace: stack,
      );
    }
  }

  Future<void> _event({
    required String name,
    Map<String, Object>? parameters,
  }) => _send(() => _analytics.logEvent(name: name, parameters: parameters));

  @override
  Future<void> identify(String userId) =>
      _send(() => _analytics.setUserId(id: userId));

  @override
  Future<void> reset() async {
    await Future.wait([
      _send(() => _analytics.setUserId(id: null)),
      _send(
        () => _analytics.setUserProperty(name: 'account_type', value: null),
      ),
    ]);
  }

  @override
  Future<void> setAccountType({required bool isGuest}) => _send(
    () => _analytics.setUserProperty(
      name: 'account_type',
      value: isGuest ? 'guest' : 'registered',
    ),
  );

  @override
  Future<void> guestUpgraded() => _event(name: 'guest_upgraded');

  @override
  Future<void> gameCreated({
    required String gameId,
    required String access,
    required String timingMode,
    required bool rated,
  }) => _event(
    name: 'game_created',
    parameters: {
      'game_id': gameId,
      'access': access,
      'timing_mode': timingMode,
      'rated': rated ? 1 : 0,
    },
  );

  @override
  Future<void> gameStarted({
    required String gameId,
    required int playerCount,
  }) => _event(
    name: 'game_started',
    parameters: {'game_id': gameId, 'player_count': playerCount},
  );

  @override
  Future<void> gameFinished({required String gameId}) =>
      _event(name: 'game_finished', parameters: {'game_id': gameId});

  @override
  Future<void> forfeit() => _event(name: 'forfeit');

  @override
  Future<void> joinByCode() => _event(name: 'join_by_code');

  @override
  Future<void> friendRequestSent() => _event(name: 'friend_request_sent');

  @override
  Future<void> friendAccepted() => _event(name: 'friend_accepted');

  @override
  Future<void> wireEnumFallback({
    required String enumType,
    required String surface,
  }) => _event(
    name: 'wire_enum_fallback',
    parameters: {'enum_type': enumType, 'surface': surface},
  );
}
