import 'package:eigen_flutter/eigen_flutter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'only pending, connected seats tick, and untimed frames hide clocks',
    (tester) async {
      final start = DateTime.now().millisecondsSinceEpoch - 3000;
      final timing = TimingContext(
        clock: ServerClock(),
        playerTimes: const [60000, 40000],
        turnStartedAt: start,
      );
      final values = <int, (Duration, bool)>{};
      Future<void> show(
        List<int> pending, {
        bool paused = false,
        bool timed = true,
      }) async {
        values.clear();
        final frame = GameFrame(
          observation: null,
          pendingPlayers: pending,
          version: 1,
          timing: timed ? timing : TimingContext(clock: ServerClock()),
        );
        await tester.pumpWidget(
          Column(
            children: [
              for (var i = 0; i < 2; i++)
                PlayerTimerBuilder(
                  frame: frame,
                  playerIndex: i,
                  isPaused: paused,
                  builder: (_, left, running) {
                    values[i] = (left, running);
                    return const SizedBox();
                  },
                ),
            ],
          ),
        );
      }

      await show([0, 1]);
      expect(values[0]!.$2, isTrue);
      expect(values[1]!.$2, isTrue);
      expect(values[0]!.$1, lessThan(const Duration(minutes: 1)));
      await show([1]);
      expect(values[0], (const Duration(minutes: 1), false));
      final remaining = values[1]!.$1;
      await show([1], paused: true);
      expect(values[1], (remaining, false));
      await show([], timed: false);
      expect(values, isEmpty);
    },
  );
}
