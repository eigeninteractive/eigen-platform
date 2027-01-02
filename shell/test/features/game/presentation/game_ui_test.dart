import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/features/game/presentation/extensions/game_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('status and result icons stay readable with a custom seed', () {
    const branding = Branding(appName: 'Example', seedColor: Colors.deepOrange);
    for (final brightness in Brightness.values) {
      for (final high in [false, true]) {
        final colors = branding
            .themeFor(brightness, highContrast: high)
            .colorScheme;
        for (final badge in [
          for (final status in GameStatus.values) status.badge(colors),
          for (final result in <OutcomeResultEnum?>[
            ...OutcomeResultEnum.values,
            null,
          ])
            result.badge(colors),
        ]) {
          final a = badge.foregroundColor!.computeLuminance();
          final b = badge.backgroundColor!.computeLuminance();
          final ratio = (a + 0.05) / (b + 0.05);
          expect(ratio < 1 ? 1 / ratio : ratio, greaterThanOrEqualTo(3));
        }
      }
    }
  });
}
