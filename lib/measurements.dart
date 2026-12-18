part of 'main.dart';

class Measurements extends StatefulWidget {
  final SharedPreferences db;
  final VoidCallback onSave;
  const Measurements(this.db, this.onSave, {super.key});
  @override
  State<Measurements> createState() => _MeasurementsState();
}

class _MeasurementsState extends State<Measurements> {
  SharedPreferences get db => widget.db;
  late bool feet = db.getBool('feet') ?? false, lb = db.getBool('lb') ?? false;
  late double cm = db.getDouble('height') ?? 175,
      kg = db.getDouble('weight') ?? 70;
  late int sex = db.getInt('sex') ?? -1,
      activity = db.getInt('activity') ?? -1,
      goal = db.getInt('goal') ?? 0,
      meals = db.getInt('mealCount') ?? 3;
  late double factor = db.getDouble('proteinRate') ?? .8;
  final height = TextEditingController(),
      inches = TextEditingController(),
      weight = TextEditingController(),
      age = TextEditingController();
  String get unit => lb ? 'lb' : 'kg';
  double get scale => lb ? pound : 1;
  String show(double v) =>
      v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  void displayHeight() {
    if (feet) {
      final total = (cm / 2.54 * 100).round();
      height.text = (total ~/ 1200).toString();
      inches.text = show(total % 1200 / 100);
    } else {
      height.text = show(cm);
    }
  }

  @override
  void initState() {
    super.initState();
    displayHeight();
    weight.text = show(kg / scale);
    age.text = db.getInt('age')?.toString() ?? '';
  }

  @override
  void dispose() {
    for (final c in [height, inches, weight, age]) {
      c.dispose();
    }
    super.dispose();
  }

  double read(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? double.nan;
  Widget input(TextEditingController c, String name, String suffix) =>
      TextField(
        controller: c,
        decoration: InputDecoration(
          labelText: name,
          suffixText: suffix,
          border: const OutlineInputBorder(),
        ),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {
          if (c == weight) kg = read(weight) * scale;
          if (c == height || c == inches) {
            final a = read(height),
                b = inches.text.isEmpty ? 0.0 : read(inches);
            cm = !feet
                ? a
                : a % 1 == 0 && b >= 0 && b < 12
                ? (a * 12 + b) * 2.54
                : double.nan;
          }
        }),
      );
  Widget select(
    String label,
    List<String> options,
    int value,
    ValueChanged<int> update,
  ) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: DropdownButtonFormField<int>(
      initialValue: value < 0 ? null : value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (int i = 0; i < options.length; i++)
          DropdownMenuItem(value: i, child: Text(options[i])),
      ],
      onChanged: (i) => setState(() => update(i!)),
    ),
  );
  Widget toggle(List<String> names, bool value, ValueChanged<bool> update) =>
      Wrap(
        spacing: 8,
        children: [
          for (int i = 0; i < 2; i++)
            ChoiceChip(
              label: Text(
                names[i],
                style: TextStyle(
                  color: value == (i == 1) ? Colors.black : Colors.white,
                ),
              ),
              showCheckmark: false,
              selectedColor: lime,
              selected: value == (i == 1),
              onSelected: (v) {
                if (v) setState(() => update(i == 1));
              },
            ),
        ],
      );
  @override
  Widget build(BuildContext context) {
    final years = int.tryParse(age.text) ?? 0;
    final valid = cm >= 90 && cm <= 250 && kg >= 25 && kg <= 350;
    final adult = years >= 20 && years <= 120;
    final bmi = bmiOf(kg, cm);
    final plan = valid && adult && sex >= 0 && activity >= 0
        ? calculate(kg, cm, years, sex == 0, activity, goal, meals, factor)
        : null;
    final history = db.getStringList('bmi') ?? [];
    final m2 = valid ? cm * cm / 10000 / scale : 0.0;
    final low = (18.5 * m2 * 10).ceil() / 10,
        high = ((25 * m2 * 10).ceil() - 1) / 10;
    String diff(double d) => ((d * 10).ceil() / 10).toStringAsFixed(1);
    void save() {
      db.setDouble('height', cm);
      db.setDouble('weight', kg);
      db.setBool('feet', feet);
      db.setBool('lb', lb);
      if (adult) {
        db.setInt('age', years);
      } else {
        db.remove('age');
      }
      db.setInt('sex', sex);
      db.setInt('activity', activity);
      db.setInt('goal', goal);
      db.setDouble('proteinRate', factor);
      db.setInt('mealCount', meals);
      db.setBool('hasPlan', plan != null);
      final day = DateTime.now().toString().substring(0, 10);
      db.setStringList('bmi', [
        '$day   ${show(kg / scale)} $unit   •   BMI ${bmi.toStringAsFixed(1)}',
        ...history,
      ]);
      widget.onSave();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            plan == null
                ? 'BMI saved. Complete your profile for daily targets.'
                : 'Saved • See your targets in Meals',
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('BMI calculator', style: bold(34)),
        const SizedBox(height: 12),
        const Text(
          'For adults aged 20+. The example measurements are editable.',
        ),
        toggle(['cm', 'ft + in'], feet, (v) {
          feet = v;
          if (cm.isFinite) {
            displayHeight();
          } else {
            height.clear();
            inches.clear();
          }
        }),
        Row(
          children: [
            Expanded(child: input(height, 'Height', feet ? 'ft' : 'cm')),
            if (feet) ...[
              const SizedBox(width: 10),
              Expanded(child: input(inches, 'Inches', 'in')),
            ],
          ],
        ),
        toggle(['kg', 'lbs'], lb, (v) {
          lb = v;
          weight.text = kg.isFinite ? show(kg / scale) : '';
        }),
        input(weight, 'Weight', unit),
        const SizedBox(height: 14),
        if (valid)
          box(
            Column(
              children: [
                Text(bmi.toStringAsFixed(1), style: bold(50, lime)),
                if (adult || age.text.isEmpty) ...[
                  Text(category(bmi), style: bold(22)),
                  const SizedBox(height: 12),
                  Text(
                    'Healthy BMI range at this height\n$low – $high $unit',
                    textAlign: TextAlign.center,
                  ),
                  const Divider(),
                  Text(
                    bmi < 18.5
                        ? 'About ${diff(low - kg / scale)} $unit below the range. Discuss gradual gain with a clinician, especially after unexpected loss.'
                        : bmi >= 25
                        ? 'About ${diff(kg / scale - high)} $unit above the range. Consider regular activity and balanced portions. Ask whether weight loss is right for you.'
                        : 'Within the range. No change indicated by BMI alone. Keep active and eat a variety of foods.',
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'BMI is a screening measure. Muscle mass and pregnancy can affect its interpretation.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ] else
                  const Text('Adult categories require an age of 20 or above.'),
              ],
            ),
          )
        else
          const Text(
            'Check height (90–250 cm), weight (25–350 kg) and inches (0 to under 12).',
          ),
        Text('Daily targets', style: bold(26)),
        const SizedBox(height: 8),
        const Text(
          'General adult estimates. Seek individual advice during pregnancy, breastfeeding, eating disorder recovery or for medical diets.',
        ),
        const SizedBox(height: 14),
        input(age, 'Age', 'years'),
        select(
          'Sex for energy equation',
          ['Male', 'Female'],
          sex,
          (i) => sex = i,
        ),
        select('Usual activity', activities, activity, (i) => activity = i),
        select('Weight goal', goals, goal, (i) => goal = i),
        select(
          'Meals per day',
          ['2', '3', '4', '5', '6'],
          meals - 2,
          (i) => meals = i + 2,
        ),
        select(
          'Protein basis',
          [
            'General • 0.8 g/kg',
            'Athletic training • 1.2 g/kg',
            'Athletic training • 1.6 g/kg',
          ],
          [.8, 1.2, 1.6].indexOf(factor),
          (i) => factor = [.8, 1.2, 1.6][i],
        ),
        const SizedBox(height: 14),
        if (plan != null)
          planCard(plan, goal, factor, kg)
        else if (!adult || sex < 0 || activity < 0)
          const Text(
            'Enter age (20–120), sex and activity to estimate daily needs.',
          )
        else
          const Text(
            'No automatic target for these measurements or goal. Check the entries or discuss a suitable plan with a dietitian.',
          ),
        const SizedBox(height: 14),
        action(
          'Save result',
          valid && (age.text.isEmpty || adult) ? save : null,
        ),
        const SizedBox(height: 16),
        for (final entry in history.take(10)) ListTile(title: Text(entry)),
      ],
    );
  }
}

Widget planCard(Targets p, int goal, double rate, double kg) => box(
  Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('${p.energy} kcal / day', style: bold(27, lime)),
      Text(
        '${goals[goal]} • ${p.base} maintenance ${['', '− 300', '+ 300'][goal]} kcal',
      ),
      const SizedBox(height: 12),
      Text('≈ ${p.perMeal} kcal per meal', style: bold(20)),
      Text(
        'If divided evenly across ${p.meals} meals, including snacks in the total.',
      ),
      const Divider(),
      Text(
        'Protein   ${p.protein} g   •   Fiber   ${p.fiber} g',
        style: bold(18),
      ),
      Text(
        '${kg.toStringAsFixed(1)} kg × $rate g/kg for protein. Fiber uses 14 g per 1,000 kcal.',
      ),
      const SizedBox(height: 10),
      const Text(
        'Maintenance uses the adult DRI equation. Goal adjustments are starting estimates. Review your weight trend and adjust with a professional.',
        style: TextStyle(color: Colors.white70),
      ),
    ],
  ),
);
