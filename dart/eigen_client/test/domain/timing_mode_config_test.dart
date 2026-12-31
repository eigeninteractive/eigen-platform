import 'package:checks/checks.dart';
import 'package:eigen_client/eigen_client.dart';
import 'package:test/test.dart';

void main() {
  test(
    'clock bands accept fixed values and reject reversed or nonpositive limits',
    () {
      check(const PerActionConfig(minSeconds: 10, maxSeconds: 10).maxSeconds)
          .equals(10);
      check(
        const BudgetConfig(
          minBudgetSeconds: 60,
          maxBudgetSeconds: 60,
        ).minBudgetSeconds,
      ).equals(60);
      check(() => PerActionConfig(minSeconds: 0, maxSeconds: 30))
          .throws<AssertionError>();
      check(() => BudgetConfig(maxBudgetSeconds: 119)).throws<AssertionError>();
      check(
        () => BudgetConfig(
          maxBudgetSeconds: 150,
          minIncrementSeconds: 3,
          maxIncrementSeconds: 2,
        ),
      ).throws<AssertionError>();
    },
  );
}
