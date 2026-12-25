import 'package:flutter/material.dart';

void main() => runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const DefaultTabController(length: 2, child: HomePage()),
    ));

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Smart Unit & CGPA'),
          bottom: const TabBar(tabs: [Tab(text: 'Converter'), Tab(text: 'CGPA')]),
        ),
        body: const TabBarView(children: [ConverterTab(), GpaTab()]),
      );
}

// Value of one unit in the base unit (metres or kilograms)
const factors = <String, Map<String, double>>{
  'Length': {'m': 1, 'km': 1000, 'cm': 0.01, 'ft': 0.3048, 'in': 0.0254, 'mi': 1609.344},
  'Weight': {'kg': 1, 'g': 0.001, 'lb': 0.45359237},
};
const temps = ['°C', '°F', 'K'];

class ConverterTab extends StatefulWidget {
  const ConverterTab({super.key});
  @override
  State<ConverterTab> createState() => _ConverterTabState();
}

class _ConverterTabState extends State<ConverterTab>
    with AutomaticKeepAliveClientMixin {
  final input = TextEditingController();
  String category = 'Temperature', from = '°C', to = '°F';

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  List<String> get units =>
      category == 'Temperature' ? temps : factors[category]!.keys.toList();

  String? get error {
    if (input.text.trim().isEmpty) return null;
    final v = double.tryParse(input.text.trim());
    if (v == null || !v.isFinite) return 'Enter a valid number';
    if (category != 'Temperature' && v < 0) return '$category cannot be negative';
    if (category == 'Temperature' && toCelsius(v) < -273.15) {
      return 'Below absolute zero';
    }
    return null;
  }

  double toCelsius(double v) =>
      from == '°F' ? (v - 32) * 5 / 9 : from == 'K' ? v - 273.15 : v;

  String get result {
    final v = double.tryParse(input.text.trim());
    if (v == null || error != null) return '—';
    double out;
    if (category == 'Temperature') {
      final c = toCelsius(v);
      out = to == '°F' ? c * 9 / 5 + 32 : to == 'K' ? c + 273.15 : c;
    } else {
      out = v * factors[category]![from]! / factors[category]![to]!;
    }
    return '${out.toStringAsFixed(4)} $to';
  }

  Widget picker(String value, ValueChanged<String> onPick) => DropdownButton<String>(
        value: value,
        items: [for (final u in units) DropdownMenuItem(value: u, child: Text(u))],
        onChanged: (u) => setState(() => onPick(u!)),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView(padding: const EdgeInsets.all(16), children: [
      SegmentedButton<String>(
        segments: [
          for (final c in ['Temperature', 'Length', 'Weight'])
            ButtonSegment(value: c, label: Text(c, style: const TextStyle(fontSize: 12)))
        ],
        selected: {category},
        showSelectedIcon: false,
        onSelectionChanged: (s) => setState(() {
          category = s.first;
          from = units[0];
          to = units[1];
          input.clear();
        }),
      ),
      TextField(
        controller: input,
        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        decoration: InputDecoration(labelText: 'Value', errorText: error),
        onChanged: (_) => setState(() {}),
      ),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        picker(from, (u) => from = u),
        const Icon(Icons.arrow_forward),
        picker(to, (u) => to = u),
      ]),
      const SizedBox(height: 24),
      Text(result,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium),
    ]);
  }
}

class Course {
  Course(this.code, this.units, this.grade);
  final String code, grade;
  final int units;
}

const points = {'A': 5, 'B': 4, 'C': 3, 'D': 2, 'E': 1, 'F': 0};

class GpaTab extends StatefulWidget {
  const GpaTab({super.key});
  @override
  State<GpaTab> createState() => _GpaTabState();
}

class _GpaTabState extends State<GpaTab> with AutomaticKeepAliveClientMixin {
  final formKey = GlobalKey<FormState>();
  final code = TextEditingController();
  final unit = TextEditingController();
  final prevCgpa = TextEditingController();
  final prevUnits = TextEditingController();
  final courses = <Course>[];
  String grade = 'A';

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    for (final c in [code, unit, prevCgpa, prevUnits]) {
      c.dispose();
    }
    super.dispose();
  }

  void add() {
    if (!formKey.currentState!.validate()) return;
    setState(() => courses
        .add(Course(code.text.trim().toUpperCase(), int.parse(unit.text), grade)));
    code.clear();
    unit.clear();
  }

  int get totalUnits => courses.fold(0, (s, c) => s + c.units);
  int get totalPoints => courses.fold(0, (s, c) => s + c.units * points[c.grade]!);

  String get summary {
    final gpa = totalUnits == 0 ? 0.0 : totalPoints / totalUnits;
    final text = 'GPA: ${gpa.toStringAsFixed(2)}';
    final a = prevCgpa.text.trim(), b = prevUnits.text.trim();
    if (a.isEmpty && b.isEmpty) return text;
    final p = double.tryParse(a);
    final u = int.tryParse(b);
    if (p == null || !(p >= 0 && p <= 5) || u == null || u <= 0) {
      return '$text\nCheck previous CGPA (0–5) and units';
    }
    final cgpa = (p * u + totalPoints) / (u + totalUnits);
    return '$text\nCGPA: ${cgpa.toStringAsFixed(2)}';
  }

  Widget previous(TextEditingController c, String label) => Expanded(
        child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label),
          onChanged: (_) => setState(() {}),
        ),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Form(
        key: formKey,
        child: Column(children: [
          TextFormField(
            controller: code,
            decoration: const InputDecoration(labelText: 'Course code'),
            validator: (v) => v!.trim().isEmpty ? 'Enter a course code' : null,
          ),
          TextFormField(
            controller: unit,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Credit units'),
            validator: (v) {
              final n = int.tryParse(v!);
              return n == null || n < 1 || n > 6 ? 'Enter 1 to 6' : null;
            },
          ),
        ]),
      ),
      Row(children: [
        const Text('Grade  '),
        DropdownButton<String>(
          value: grade,
          items: [for (final g in points.keys) DropdownMenuItem(value: g, child: Text(g))],
          onChanged: (g) => setState(() => grade = g!),
        ),
        const Spacer(),
        FilledButton(onPressed: add, child: const Text('Add course')),
      ]),
      if (courses.isEmpty) const Text('No courses yet. Add your first one above.'),
      for (final c in courses)
        ListTile(
          title: Text(c.code),
          subtitle: Text('${c.units} units, grade ${c.grade}'),
          trailing: IconButton(
            icon: const Icon(Icons.delete),
            tooltip: 'Remove course',
            onPressed: () => setState(() => courses.remove(c)),
          ),
        ),
      if (courses.isNotEmpty)
        TextButton(
          onPressed: () => setState(() => courses.clear()),
          child: const Text('Clear all courses'),
        ),
      Row(children: [
        previous(prevCgpa, 'Previous CGPA'),
        const SizedBox(width: 12),
        previous(prevUnits, 'Previous units'),
      ]),
      const SizedBox(height: 16),
      Text(summary, style: Theme.of(context).textTheme.headlineSmall),
    ]);
  }
}
