import 'dart:async';
import 'dart:developer' as developer;

import 'package:eigen_firebase/src/analytics/firebase_analytics_service.dart';
import 'package:eigen_firebase/src/notifications/firebase_notification_service.dart';
import 'package:eigen_flutter/adapters.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_app_installations/firebase_app_installations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';

/// Push is opt-in. Web uses the public VAPID key and a service worker.
/// Native delivery uses a top-level handler annotated with
/// `@pragma('vm:entry-point')`.
@immutable
final class FirebasePush {
  const FirebasePush({required this.onBackgroundMessage, this.vapidKey = ''});

  final Future<void> Function(RemoteMessage) onBackgroundMessage;
  final String vapidKey;

  void validate({required bool isWeb}) {
    if (isWeb && (vapidKey.trim().isEmpty || vapidKey.contains('REPLACE_ME'))) {
      throw StateError('FIREBASE_VAPID_KEY is required for web push');
    }
  }
}

/// Call from `runEigenShell(initializeAdapter: ...)` or after binding
/// initialization when embedding. Choose each service independently after
/// resolving consent. Disabled services leave Eigen's defaults in place.
Future<List<Override>> initializeEigenFirebase({
  required FirebaseOptions firebaseOptions,
  FirebasePush? push,
  bool analyticsEnabled = false,
  bool crashlyticsEnabled = false,
}) async {
  if (kIsWeb && !analyticsEnabled && push == null) return const [];
  await Firebase.initializeApp(options: firebaseOptions);
  final overrides = <Override>[];

  // On Android the SDK remembers collection overrides across launches.
  // On web, creating the Analytics instance can itself begin collection.
  if (!kIsWeb || analyticsEnabled) {
    try {
      final analytics = FirebaseAnalytics.instance;
      await analytics.setAnalyticsCollectionEnabled(analyticsEnabled);
      if (analyticsEnabled) {
        overrides.add(
          analyticsServiceProvider.overrideWithValue(
            FirebaseAnalyticsService(analytics),
          ),
        );
        overrides.add(
          navigationObserversProvider.overrideWithValue([
            FirebaseAnalyticsObserver(analytics: analytics),
          ]),
        );
      }
    } catch (error, stack) {
      developer.log(
        'Analytics unavailable',
        name: 'eigen_firebase',
        error: error,
        stackTrace: stack,
      );
    }
  }
  if (!kIsWeb) {
    try {
      final crashes = FirebaseCrashlytics.instance;
      await crashes.setCrashlyticsCollectionEnabled(crashlyticsEnabled);
      if (crashlyticsEnabled) {
        // Preserve the app's error handling. A failed report must never
        // generate another uncaught error and recursively report itself.
        Future<void> report(Object error, StackTrace? stack) async {
          try {
            await crashes.recordError(
              error,
              stack,
              fatal: true,
              printDetails: false,
            );
          } catch (failure, trace) {
            developer.log(
              'Crash report failed',
              name: 'eigen_firebase',
              error: failure,
              stackTrace: trace,
            );
          }
        }

        final frameworkHandler = FlutterError.onError;
        final platformHandler = PlatformDispatcher.instance.onError;
        FlutterError.onError = (details) {
          unawaited(report(details.exception, details.stack));
          frameworkHandler?.call(details);
        };
        PlatformDispatcher.instance.onError = (error, stack) {
          unawaited(report(error, stack));
          return platformHandler?.call(error, stack) ?? true;
        };
      }
    } catch (error, stack) {
      developer.log(
        'Crashlytics unavailable',
        name: 'eigen_firebase',
        error: error,
        stackTrace: stack,
      );
    }
  }
  if (push != null) {
    try {
      push.validate(isWeb: kIsWeb);
      if (!kIsWeb) {
        FirebaseMessaging.onBackgroundMessage(push.onBackgroundMessage);
      }
      final messaging = FirebaseMessaging.instance;
      final installations = FirebaseInstallations.instance;
      overrides.add(
        notificationServiceProvider.overrideWith((ref) {
          final activeGameId = ref.watch(activeGameIdResolverProvider);
          return FirebaseNotificationService(
            messaging: messaging,
            installations: installations,
            installationRepository: ref.watch(
              deviceInstallationRepositoryProvider,
            ),
            localNotifications: FlutterLocalNotificationsPlugin(),
            preferences: SharedPreferencesAsync(),
            currentUserId: () => ref.read(authServiceProvider).currentUser?.id,
            activeGameId: activeGameId,
            vapidKey: push.vapidKey,
          );
        }),
      );
    } catch (error, stack) {
      developer.log(
        'Messaging unavailable',
        name: 'eigen_firebase',
        error: error,
        stackTrace: stack,
      );
    }
  }
  return overrides;
}
