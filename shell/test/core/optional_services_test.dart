import 'package:eigen_shell/src/app_runner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'optional service failures leave the default providers in place',
    () async {
      expect(
        await initializeOptionalServices(
          () => throw StateError('missing configuration'),
        ),
        isEmpty,
      );
      expect(
        await initializeOptionalServices(
          () async => throw Exception('offline'),
        ),
        isEmpty,
      );
    },
  );
}
