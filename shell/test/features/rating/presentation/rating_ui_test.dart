import 'package:checks/checks.dart';
import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_shell/src/features/rating/presentation/extensions/rating_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final colorScheme = ColorScheme.fromSeed(seedColor: Colors.purple);

  test('only rating gains receive emphasis', () {
    check(_delta(12).color(colorScheme)).equals(colorScheme.primary);
    check(_delta(-12).color(colorScheme)).equals(colorScheme.onSurfaceVariant);
    check(_delta(0).color(colorScheme)).equals(colorScheme.onSurfaceVariant);
  });
}

RatingDelta _delta(int displayChange) => RatingDelta(
  identity: RatingIdentity(userId: 'player', botId: null),
  pool: 'rapid',
  muBefore: 25,
  sigmaBefore: 8,
  displayBefore: 1000,
  muAfter: 26,
  sigmaAfter: 7,
  displayAfter: 1000 + displayChange,
  displayChange: displayChange,
);
