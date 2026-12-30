import 'package:eigen_firebase/eigen_firebase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FirebaseAdapterConfig.validate', () {
    test('accepts native configuration without a VAPID key', () {
      const config = FirebaseAdapterConfig(vapidKey: '');

      expect(() => config.validate(isWeb: false), returnsNormally);
    });

    test('accepts complete web configuration and an auth host', () {
      const config = FirebaseAdapterConfig(vapidKey: 'public-vapid-key');

      expect(() => config.validate(isWeb: true), returnsNormally);
    });

    test('reports all missing required web declarations', () {
      const config = FirebaseAdapterConfig(vapidKey: '');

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
