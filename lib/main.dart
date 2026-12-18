import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'trainer.dart';
import 'player.dart';
import 'targets.dart';
part 'measurements.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(Stride(await SharedPreferences.getInstance()));
}

const bg = Color(0xff0a0a0a), panel = Color(0xff1c1c1e);
TextStyle bold(double size, [Color color = Colors.white]) => TextStyle(
  fontWeight: FontWeight.w900,
  fontStyle: FontStyle.italic,
  fontSize: size,
  color: color,
  letterSpacing: -.6,
);
Widget box(Widget child) => Container(
  margin: const EdgeInsets.only(bottom: 14),
  padding: const EdgeInsets.all(18),
  decoration: BoxDecoration(
    color: panel,
    borderRadius: BorderRadius.circular(22),
  ),
  child: child,
);
Widget action(String name, VoidCallback? tap) => FilledButton(
  onPressed: tap,
  child: Text(name, style: bold(18, Colors.black)),
);
const standardPlans = {
  'Legs': [0, 8],
  'Abs': [3, 17],
  'Arms': [1, 16],
  'Cardio': [2, 7],
  'Back': [19, 5],
  'Chest': [4, 18],
  'Shoulders': [9, 6],
  'Glutes': [10, 11],
  'Full body': [7, 0, 4, 19, 3, 10],
};
final gymPlans = {
  ...standardPlans,
  'Legs': [13, 0, 8],
  'Back': [12, 5],
  'Shoulders': [14, 9],
  'Chest': [15, 18],
  'Full body': [13, 12, 15, 14, 3, 10],
};
Map<String, List<int>> plansFor(int place) =>
    place == 1 ? gymPlans : standardPlans;
List<int> buildRoutine(int place, String group, int level) {
  final base = plansFor(place)[group]!;
  return [for (int i = 0; i < level + 3; i++) ...base];
}

class Stride extends StatelessWidget {
  final SharedPreferences prefs;
  const Stride(this.prefs, {super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Stride',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(
        primary: lime,
        onPrimary: Colors.black,
        surface: panel,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    ),
    home: Home(prefs),
  );
}

class Home extends StatefulWidget {
  final SharedPreferences prefs;
  const Home(this.prefs, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  SharedPreferences get db => widget.prefs;
  int page = 0, level = 0, place = 0;
  String group = 'Legs';
  final locations = ['Home', 'Gym', 'Outdoor'],
      levels = ['Beginner', 'Intermediate', 'Professional'];
  int get work => [20, 30, 45][level];
  int get rest => [30, 20, 15][level];
  Map<String, List<int>> get plans => plansFor(place);
  List<int> get routine => buildRoutine(place, group, level);
  List<String> logs(String key) => db.getStringList(key) ?? [];
  void save(String key, String line) {
    setState(() {
      db.setStringList(key, [line, ...logs(key)]);
    });
  }

  String date(DateTime d) => d.toString().substring(0, 10);
  String get today => date(DateTime.now());
  Widget title(String s) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Text(s, style: bold(36)),
  );
  Widget choices(List<String> labels, int current, ValueChanged<int> update) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Wrap(
          spacing: 8,
          children: [
            for (int i = 0; i < labels.length; i++)
              ChoiceChip(
                showCheckmark: false,
                label: Text(labels[i]),
                selectedColor: lime,
                labelStyle: TextStyle(
                  color: i == current ? Colors.black : Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                selected: i == current,
                onSelected: (_) => setState(() => update(i)),
              ),
          ],
        ),
      );
  Widget dashboard() {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - now.weekday + 1);
    final history = logs('sessions');
    final count = history.where((s) => s.compareTo(date(monday)) >= 0).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title('Today'),
        box(
          Column(
            children: [
              const Text('THIS WEEK'),
              const SizedBox(height: 18),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.square(
                    dimension: 156,
                    child: CircularProgressIndicator(
                      value: (count / 5).clamp(0, 1),
                      strokeCap: StrokeCap.round,
                      strokeWidth: 12,
                      backgroundColor: Colors.white12,
                    ),
                  ),
                  Column(
                    children: [
                      Text('$count/5', style: bold(42)),
                      const Text('Workouts'),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (int i = 0; i < 7; i++)
                    Column(
                      children: [
                        Text('MTWTFSS'[i]),
                        Icon(
                          history.any(
                                (s) => s.startsWith(
                                  date(
                                    DateTime(
                                      monday.year,
                                      monday.month,
                                      monday.day + i,
                                    ),
                                  ),
                                ),
                              )
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                          color: i == now.weekday - 1 ? lime : Colors.white54,
                          size: 18,
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        box(
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(group, style: bold(28)),
                    Text('${locations[place]} • ${levels[level]}'),
                  ],
                ),
              ),
              SizedBox.square(
                dimension: 116,
                child: Trainer(routine.first, .42),
              ),
            ],
          ),
        ),
        action('Choose workout', () => setState(() => page = 1)),
        const SizedBox(height: 22),
        Text('Recent workouts', style: bold(22)),
        if (history.isEmpty)
          const Text('Finish your first session to start tracking.'),
        for (final item in history.take(8))
          ListTile(contentPadding: EdgeInsets.zero, title: Text(item)),
      ],
    );
  }

  Widget workouts() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      title('Workouts'),
      choices(locations, place, (i) => place = i),
      DropdownButtonFormField<int>(
        initialValue: level,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: 'Level',
        ),
        items: [
          for (int i = 0; i < 3; i++)
            DropdownMenuItem(value: i, child: Text(levels[i])),
        ],
        onChanged: (i) => setState(() => level = i!),
      ),
      const SizedBox(height: 14),
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: .9,
        children: [
          for (final entry in plans.entries)
            InkWell(
              onTap: () => setState(() => group = entry.key),
              child: Container(
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: group == entry.key ? lime : panel,
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Expanded(child: Trainer(entry.value.first, .42)),
                    Text(entry.key, style: bold(15)),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 14),
      Text('${routine.length} intervals • ${work}s work • ${rest}s rest'),
      Text(
        {
          for (final id in plans[group]!)
            if (const [1, 5, 9, 14, 16].contains(id))
              "Dumbbells"
            else if (id == 12)
              "Cable station"
            else if (id == 13)
              "Leg extension machine"
            else if (id == 15)
              "Chest press machine",
        }.join(" • "),
        style: const TextStyle(color: lime),
      ),
      Text(routine.toSet().map((i) => moves[i]).join('  /  ')),
      const SizedBox(height: 14),
      action(
        'Start • ${clockText((work + rest) * routine.length - rest)}',
        () async {
          final done = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => Player(
                routine,
                work,
                rest,
                '${locations[place]} / ${levels[level]}',
              ),
            ),
          );
          if (done == true && mounted) {
            save(
              'sessions',
              '$today   $group • ${locations[place]} • ${levels[level]}',
            );
            setState(() => page = 0);
          }
        },
      ),
    ],
  );
  Widget step(
    String label,
    String unit,
    double value,
    double low,
    double high,
    ValueChanged<double> update,
  ) => box(
    Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label),
              Text('$value $unit', style: bold(22)),
            ],
          ),
        ),
        for (final d in [-1, 1])
          IconButton(
            onPressed: () =>
                setState(() => update((value + d).clamp(low, high))),
            icon: Icon(d < 0 ? Icons.remove : Icons.add),
          ),
      ],
    ),
  );
  Widget bmi() => Measurements(db, () => setState(() {}));
  Widget nutrition() {
    final key = 'meal-$today';
    final meals = logs(key).map((s) => jsonDecode(s) as List).toList();
    double sum(int i) => meals.fold(
      0.0,
      (v, row) => v + (i < row.length ? (row[i] as num? ?? 0) : 0),
    );
    final kg = db.getDouble('weight') ?? 70;
    final rate = db.getDouble('proteinRate') ?? .8;
    final goal = db.getInt('goal') ?? 0;
    final plan = db.getBool('hasPlan') == true
        ? calculate(
            kg,
            db.getDouble('height')!,
            db.getInt('age')!,
            db.getInt('sex') == 0,
            db.getInt('activity')!,
            goal,
            db.getInt('mealCount')!,
            rate,
          )
        : null;
    final missing = meals.any((m) => m.length < 6 || m[5] == null);
    Widget progress(String label, int i, int? target, String unit) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label   ${sum(i).round()}${target == null ? "" : " / $target"} $unit',
          style: bold(18, lime),
        ),
        if (target != null)
          LinearProgressIndicator(value: (sum(i) / target).clamp(0, 1)),
        const SizedBox(height: 10),
      ],
    );
    final water = db.getInt('water-$today') ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title('Nutrition'),
        box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Today • ${sum(1).round()} kcal', style: bold(26)),
              if (plan != null)
                Text(
                  '${plan.energy} kcal target • ${(plan.energy - sum(1).round()).abs()} kcal ${sum(1).round() > plan.energy ? "over" : "remaining"}',
                ),
              const SizedBox(height: 14),
              progress('Protein', 2, plan?.protein, 'g'),
              progress('Fiber', 5, plan?.fiber, 'g'),
              if (missing)
                const Text('Partial fiber total • some meals have no entry.'),
              Text(
                'Carbs   ${sum(3).round()} g      Fat   ${sum(4).round()} g',
              ),
            ],
          ),
        ),
        action(
          'Add meal or scan photo',
          () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  Meal((row) => save('meal-$today', jsonEncode(row))),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (plan != null) planCard(plan, goal, rate, kg),
        TextButton(
          onPressed: () => setState(() => page = 2),
          child: Text(
            plan == null ? 'Set daily targets in BMI' : 'Edit goals in BMI',
          ),
        ),
        step(
          'Water • glasses',
          '× 250 ml',
          water.toDouble(),
          0,
          100,
          (v) => db.setInt('water-$today', v.toInt()),
        ),
        for (int i = 0; i < meals.length; i++)
          ListTile(
            title: Text(meals[i][0]),
            subtitle: Text('${meals[i][1]} kcal'),
            trailing: IconButton(
              icon: const Icon(Icons.undo),
              onPressed: () => setState(() {
                db.setStringList(key, logs(key).toList()..removeAt(i));
              }),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: bg,
      centerTitle: true,
      title: Text('STRIDE', style: bold(26, lime)),
    ),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            key: ValueKey(page),
            padding: const EdgeInsets.all(18),
            child: [dashboard, workouts, bmi, nutrition][page](),
          ),
        ),
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: page,
      onDestinationSelected: (v) => setState(() => page = v),
      indicatorColor: lime,
      destinations: [
        for (final item in [
          ('Home', Icons.home),
          ('Workouts', Icons.fitness_center),
          ('BMI', Icons.monitor_weight),
          ('Meals', Icons.restaurant),
        ])
          NavigationDestination(
            icon: Icon(item.$2),
            selectedIcon: Icon(item.$2, color: Colors.black),
            label: item.$1,
          ),
      ],
    ),
  );
}

class Meal extends StatefulWidget {
  final ValueChanged<List> save;
  const Meal(this.save, {super.key});
  @override
  State<Meal> createState() => _MealState();
}

class _MealState extends State<Meal> {
  static const endpoint = String.fromEnvironment('MEAL_URL');
  final fields = List.generate(6, (_) => TextEditingController());
  final labels = [
    'Meal & portions',
    'Calories (kcal)',
    'Protein (g)',
    'Carbs (g)',
    'Fat (g)',
    'Fiber (g, optional)',
  ];
  Uint8List? image;
  String note = '';
  bool busy = false;
  @override
  void dispose() {
    for (final f in fields) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> pick(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) {
        setState(() {
          image = bytes;
          note = endpoint.isEmpty
              ? 'Photo analysis is not configured. Enter values manually.'
              : 'Estimate sends this photo to the configured server and OpenAI.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => note = 'Could not open photo. Try another file.');
      }
    }
  }

  Future<void> scan() async {
    setState(() {
      busy = true;
      note = 'Estimating…';
    });
    try {
      final response = await http
          .post(
            Uri.parse(endpoint),
            headers: {'Content-Type': 'application/octet-stream'},
            body: image!,
          )
          .timeout(const Duration(seconds: 45));
      if (!mounted) return;
      final values = jsonDecode(utf8.decode(response.bodyBytes)) as Map;
      final data = [
        'meal',
        'kcal',
        'protein',
        'carbs',
        'fat',
        'fiber',
      ].map((key) => values[key]).toList();
      if (data.first is! String || data.skip(1).take(4).any((v) => v is! num)) {
        throw const FormatException();
      }
      for (int i = 0; i < 6; i++) {
        fields[i].text = data[i]?.toString() ?? '';
      }
      note =
          'Estimate only. Check portions, oils and all values before saving.';
    } catch (_) {
      note = 'No estimate available. Check the service or enter manually.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Add meal', style: bold(24))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (image != null)
          Image.memory(
            image!,
            height: 170,
            errorBuilder: (_, e, s) => const Text('Unsupported preview'),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final source in ImageSource.values)
              TextButton.icon(
                onPressed: busy ? null : () => pick(source),
                icon: Icon(
                  source == ImageSource.camera ? Icons.camera_alt : Icons.photo,
                ),
                label: Text(source.name),
              ),
          ],
        ),
        Text(note),
        if (endpoint.isNotEmpty && image != null)
          action('Send photo & estimate', busy ? null : scan),
        for (int i = 0; i < 6; i++)
          TextField(
            controller: fields[i],
            enabled: !busy,
            decoration: InputDecoration(labelText: labels[i]),
            keyboardType: i == 0
                ? TextInputType.text
                : const TextInputType.numberWithOptions(decimal: true),
          ),
        const SizedBox(height: 22),
        action(
          'Save meal',
          busy
              ? null
              : () {
                  final nums = fields
                      .skip(1)
                      .map((f) => double.tryParse(f.text))
                      .toList();
                  if (fields.first.text.trim().isEmpty ||
                      nums
                          .take(4)
                          .any((n) => n == null || !n.isFinite || n < 0) ||
                      (fields.last.text.trim().isNotEmpty &&
                          (nums.last == null ||
                              !nums.last!.isFinite ||
                              nums.last! < 0))) {
                    setState(
                      () => note =
                          'Enter a meal name and non-negative numbers. Only fiber is optional.',
                    );
                    return;
                  }
                  widget.save([fields.first.text.trim(), ...nums]);
                  Navigator.pop(context);
                },
        ),
      ],
    ),
  );
}

