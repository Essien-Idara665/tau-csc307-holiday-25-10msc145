import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.green),
    home: const HomeScreen()));

const categories = ['Food', 'Transport', 'Data', 'Other'];

class Tx {
  Tx(this.id, this.title, this.amount, this.category, this.date, this.isIncome);
  final String id, title, category;
  final double amount;
  final DateTime date;
  final bool isIncome;

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'amount': amount, 'category': category,
    'date': date.toIso8601String(), 'isIncome': isIncome,
  };
  factory Tx.fromJson(Map<String, dynamic> j) => Tx(j['id'], j['title'],
      (j['amount'] as num).toDouble(), j['category'],
      DateTime.parse(j['date']), j['isIncome']);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Tx> items = [];
  bool loading = true;
  String type = 'All', category = 'All';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final list = jsonDecode(prefs.getString('tx') ?? '[]') as List;
    setState(() {
      items = list.map((e) => Tx.fromJson(e)).toList();
      loading = false;
    });
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tx', jsonEncode(items.map((t) => t.toJson()).toList()));
  }

  double total(bool income) => items
      .where((t) => t.isIncome == income)
      .fold(0.0, (sum, t) => sum + t.amount);

  Future<void> add() async {
    final tx = await Navigator.push<Tx>(
        context, MaterialPageRoute(builder: (_) => const AddScreen()));
    if (tx == null) return;
    setState(() => items.insert(0, tx));
    save();
  }

  void remove(Tx t) {
    final index = items.indexOf(t);
    setState(() => items.remove(t));
    save();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${t.title} deleted'),
      persist: false,
      action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            setState(() => items.insert(index, t));
            save();
          }),
    ));
  }

  Widget chips(List<String> options, String value, ValueChanged<String> pick) =>
      Wrap(spacing: 8, children: [
        for (final o in options)
          ChoiceChip(
              label: Text(o),
              selected: o == value,
              onSelected: (_) => setState(() => pick(o))),
      ]);

  @override
  Widget build(BuildContext context) {
    final shown = items
        .where((t) =>
    (type == 'All' || t.isIncome == (type == 'Income')) &&
        (category == 'All' || t.category == category))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Expense Tracker')),
      floatingActionButton: loading
          ? null
          : FloatingActionButton.extended(
          onPressed: add,
          icon: const Icon(Icons.add),
          label: const Text('Add')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
        Card(
          margin: const EdgeInsets.all(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              const Text('Balance'),
              Text('${total(true) < total(false) ? '-' : ''}₦${(total(true) - total(false)).abs().toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                Text('Income\n₦${total(true).toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.green)),
                Text('Expenses\n₦${total(false).toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.red)),
              ]),
            ]),
          ),
        ),
        chips(['All', 'Income', 'Expense'], type, (v) => type = v),
        const SizedBox(height: 8),
        chips(['All', ...categories], category, (v) => category = v),
        if (shown.isNotEmpty)
          const Padding(
              padding: EdgeInsets.all(8),
              child: Text('Swipe an item to delete it')),
        Expanded(
          child: shown.isEmpty
              ? const Center(child: Text('No transactions to show'))
              : ListView.builder(
              itemCount: shown.length,
              itemBuilder: (_, i) {
                final t = shown[i];
                return Dismissible(
                  key: ValueKey(t.id),
                  background: Container(color: Colors.red),
                  onDismissed: (_) => remove(t),
                  child: ListTile(
                    title: Text(t.title),
                    subtitle: Text(
                        '${t.category}, ${t.date.day}/${t.date.month}/${t.date.year}'),
                    trailing: Text(
                        '${t.isIncome ? '+' : '-'}₦${t.amount.toStringAsFixed(2)}'),
                  ),
                );
              }),
        ),
      ]),
    );
  }
}

class AddScreen extends StatefulWidget {
  const AddScreen({super.key});
  @override
  State<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends State<AddScreen> {
  final formKey = GlobalKey<FormState>();
  final title = TextEditingController();
  final amount = TextEditingController();
  String category = categories.first;
  DateTime date = DateTime.now();
  bool isIncome = false;

  @override
  void dispose() {
    title.dispose();
    amount.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
        context: context,
        initialDate: date,
        firstDate: DateTime(2020),
        lastDate: DateTime.now());
    if (picked != null && mounted) setState(() => date = picked);
  }

  void submit() {
    if (!formKey.currentState!.validate()) return;
    Navigator.pop(
        context,
        Tx(DateTime.now().microsecondsSinceEpoch.toString(), title.text.trim(),
            double.parse(amount.text), category, date, isIncome));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Add transaction')),
    body: Form(
      key: formKey,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        TextFormField(
          controller: title,
          decoration: const InputDecoration(labelText: 'Title'),
          validator: (v) => v!.trim().isEmpty ? 'Enter a title' : null,
        ),
        TextFormField(
          controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Amount'),
          validator: (v) {
            final n = double.tryParse(v!);
            return n == null || !n.isFinite || n <= 0
                ? 'Enter an amount above 0'
                : null;
          },
        ),
        const SizedBox(height: 16),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Expense')),
            ButtonSegment(value: true, label: Text('Income')),
          ],
          selected: {isIncome},
          onSelectionChanged: (v) => setState(() => isIncome = v.first),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 8, children: [
          for (final c in categories)
            ChoiceChip(
                label: Text(c),
                selected: c == category,
                onSelected: (_) => setState(() => category = c)),
        ]),
        TextButton(
            onPressed: pickDate,
            child: Text('Date: ${date.day}/${date.month}/${date.year}')),
        FilledButton(onPressed: submit, child: const Text('Save')),
      ]),
    ),
  );
}
