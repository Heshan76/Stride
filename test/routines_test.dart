import 'package:flutter_test/flutter_test.dart';
import 'package:stride/main.dart';
import 'package:stride/trainer.dart';

void main() {
  test('Location and muscle isolation across all levels', () {
    for (final p in [0, 1, 2]) {
      final used = <int>{};
      for (final g in plansFor(p).keys) {
        final ids = plansFor(p)[g]!;
        if (g != 'Full body') {
          for (final id in ids) {
            expect(used.add(id), isTrue);
          }
        }
        for (int l = 0; l < 3; l++) {
          final r = buildRoutine(p, g, l);
          expect(r.toSet(), ids.toSet());
          for (final i in r) {
            expect(i, lessThan(moves.length));
            if (p != 1) {
              expect(i >= 12 && i <= 15, isFalse);
            }
          }
        }
      }
    }
    expect(gymPlans['Back']!.map((i) => moves[i]), contains('Lat pulldown'));
    expect(gymPlans['Legs'], contains(13));
    expect(gymPlans['Shoulders'], contains(14));
  });
}
