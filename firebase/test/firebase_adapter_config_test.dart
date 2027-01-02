import 'package:eigen_firebase/eigen_firebase.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _handle(RemoteMessage message) async {}

void main() {
  group('FirebasePush.validate', () {
    test('accepts native configuration without a VAPID key', () {
      const config = FirebasePush(onBackgroundMessage: _handle, vapidKey: '');

      expect(() => config.validate(isWeb: false), returnsNormally);
    });

    test('accepts complete web configuration', () {
      const config = FirebasePush(
        onBackgroundMessage: _handle,
        vapidKey: 'public-vapid-key',
      );

      expect(() => config.validate(isWeb: true), returnsNormally);
    });

    test('requires a VAPID key for web push', () {
      const config = FirebasePush(onBackgroundMessage: _handle, vapidKey: '');

      expect(
        () => config.validate(isWeb: true),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('FIREBASE_VAPID_KEY is required for web'),
          ),
        ),
      );
    });
  });
}
