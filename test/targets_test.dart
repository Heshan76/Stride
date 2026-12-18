import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stride/main.dart';
import 'package:stride/targets.dart';

void main() {
  test('BMI boundaries and equivalent imperial input', () {
    expect(category(18.49), 'Underweight');
    expect(category(18.5), startsWith('Normal'));
    expect(category(25), 'Overweight');
    expect(category(30), 'Obesity');
    expect(
      bmiOf(154.324 * pound, 68.8976 * 2.54),
      closeTo(bmiOf(70, 175), .001),
    );
  });
  test('Maintenance and goals', () {
    final p = calculate(70, 175, 30, true, 0, 0, 3, .8)!;
    expect(p.energy, 2553);
    expect(p.perMeal, 851);
    expect(p.protein, 56);
    expect(p.fiber, 36);
    expect(calculate(70, 175, 30, true, 0, 1, 3, 1.2)!.energy, 2253);
    expect(calculate(70, 175, 30, true, 0, 2, 3, 1.6)!.energy, 2853);
    expect(calculate(45, 175, 30, true, 0, 1, 3, .8), isNull);
    expect(calculate(70, 175, 17, true, 0, 0, 3, .8), isNull);
    expect(maintenance(70, 175, 30, false, 0), 2195);
  });
  testWidgets('Typed measurements convert and save to Meals', (t) async {
    SharedPreferences.setMockInitialValues({
      'age': 30,
      'sex': 0,
      'activity': 0,
      'meal-${DateTime.now().toString().substring(0, 10)}': <String>[
        '["Rice",200,4,44,1]',
        '["Beans",120,6,20,2,5]',
      ],
    });
    final db = await SharedPreferences.getInstance();
    await t.pumpWidget(Stride(db));
    Future<void> tap(String name) async {
      final f = find.text(name).last;
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap('BMI');
    await tap('ft + in');
    await tap('lbs');
    for (int i = 0; i < 3; i++) {
      await t.enterText(find.byType(TextField).at(i), ['5', '10', '200'][i]);
      await t.pump();
    }
    expect(find.text('Overweight'), findsOneWidget);
    await tap('Save result');
    expect(db.getDouble('weight'), closeTo(90.71847, .001));
    expect(db.getDouble('height'), closeTo(177.8, .001));
    await tap('Meals');
    expect(find.textContaining('kcal target'), findsOneWidget);
    expect(find.textContaining('Fiber   5 /'), findsOneWidget);
    expect(find.textContaining('Partial fiber'), findsOneWidget);
    expect(find.textContaining('320 kcal'), findsOneWidget);
  });
}
