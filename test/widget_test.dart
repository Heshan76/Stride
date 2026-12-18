import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stride/main.dart';

void main() {
  testWidgets('Workout, BMI and meals', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await t.pumpWidget(Stride(prefs));
    Future<void> hit(String label) async {
      final f = find.text(label).last;
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await hit('BMI');
    expect(find.text('22.9'), findsOneWidget);
    await hit('Save result');
    expect(prefs.getStringList('bmi'), hasLength(1));
    await hit('Meals');
    await hit('Add meal or scan photo');
    for (int i = 0; i < 5; i++) {
      await t.enterText(
        find.byType(TextField).at(i),
        ['Rice', '200', '4', '44', '1'][i],
      );
    }
    await hit('Save meal');
    expect(find.textContaining('200 kcal'), findsOneWidget);
    await hit('Workouts');
    final start = find.text('Start • 04:30');
    await t.ensureVisible(start);
    await t.pumpAndSettle();
    await t.tap(start);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Squat'), findsOneWidget);
    await t.tap(find.byIcon(Icons.pause));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.play_arrow));
    await t.pump();
    for (int i = 0; i < 11; i++) {
      await t.pump(const Duration(seconds: 31));
      await t.pump();
    }
    await t.pumpAndSettle();
    expect(find.text('1/5'), findsOneWidget);
  });
}
