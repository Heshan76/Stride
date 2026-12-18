const pound = .45359237;
const activities = ['Inactive', 'Low active', 'Active', 'Very active'];
const goals = ['Maintain', 'Lose weight', 'Gain weight'];
String category(double bmi) => bmi < 18.5
    ? 'Underweight'
    : bmi < 25
    ? 'Normal (healthy weight)'
    : bmi < 30
    ? 'Overweight'
    : 'Obesity';
double bmiOf(double kg, double cm) => kg * 10000 / (cm * cm);

// Adult DRI equations for energy requirements, Health Canada.
// Columns: intercept, height coefficient (cm), weight coefficient (kg).
int maintenance(double kg, double cm, int age, bool male, int activity) {
  final row = (male
      ? const [
          [753.07, 6.50, 14.10],
          [581.47, 8.30, 14.94],
          [1004.82, 6.52, 15.91],
          [-517.88, 15.61, 19.11],
        ]
      : const [
          [584.90, 5.72, 11.71],
          [575.77, 6.60, 12.14],
          [710.25, 6.54, 12.34],
          [511.83, 9.07, 12.56],
        ])[activity];
  return (row[0] - (male ? 10.83 : 7.01) * age + row[1] * cm + row[2] * kg)
      .round();
}

class Targets {
  final int energy, protein, fiber, meals, base;
  Targets(this.base, this.energy, this.protein, this.fiber, this.meals);
  int get perMeal => (energy / meals).round();
}

Targets? calculate(
  double kg,
  double cm,
  int age,
  bool male,
  int activity,
  int goal,
  int meals,
  double factor,
) {
  if (age < 20 || age > 120 || kg < 25 || kg > 350 || cm < 90 || cm > 250) {
    return null;
  }
  final bmi = bmiOf(kg, cm);
  if ((goal == 1 && bmi < 20) ||
      (goal == 2 && bmi >= 25) ||
      bmi < 16 ||
      bmi > 45) {
    return null;
  }
  final base = maintenance(kg, cm, age, male, activity);
  final energy = base + const [0, -300, 300][goal];
  if (energy < 1500 || energy > 5500) return null;
  return Targets(
    base,
    energy,
    (factor * kg).round(),
    (energy * .014).round(),
    meals,
  );
}
