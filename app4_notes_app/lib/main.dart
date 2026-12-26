import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.deepPurple),
    home: const NotesScreen()));

class Note {
  Note({required this.title, required this.body, required this.time,
      this.done = false, this.pinned = false});
  String title, body;
  DateTime time;
  bool done, pinned;

  Map<String, dynamic> toJson() => {
        'title': title, 'body': body, 'time': time.toIso8601String(),
        'done': done, 'pinned': pinned,
      };
  factory Note.fromJson(Map<String, dynamic> j) => Note(
      title: j['title'], body: j['body'], time: DateTime.parse(j['time']),
      done: j['done'], pinned: j['pinned']);
}

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});
  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<Note> notes = [];
  String query = '';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final list = jsonDecode(prefs.getString('notes') ?? '[]') as List;
    setState(() {
      notes = list.map((e) => Note.fromJson(e)).toList();
      loading = false;
    });
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('notes', jsonEncode(notes.map((n) => n.toJson()).toList()));
  }

  void change(VoidCallback action) {
    setState(action);
    save();
  }

  Future<void> edit([Note? note]) async {
    final title = TextEditingController(text: note?.title);
    final body = TextEditingController(text: note?.body);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(note == null ? 'New note' : 'Edit note'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
          TextField(controller: body, maxLines: 4, decoration: const InputDecoration(labelText: 'Details')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    if (title.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Not saved: a note needs a title')));
      return;
    }
    change(() {
      if (note == null) {
        notes.add(Note(title: title.text.trim(), body: body.text.trim(), time: DateTime.now()));
      } else {
        note.title = title.text.trim();
        note.body = body.text.trim();
        note.time = DateTime.now();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = query.toLowerCase();
    // Pinned notes first, then newest
    final shown = notes
        .where((n) => '${n.title} ${n.body}'.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => a.pinned == b.pinned
          ? b.time.compareTo(a.time)
          : (a.pinned ? -1 : 1));
    return Scaffold(
      appBar: AppBar(title: Text('Notes & Tasks (${notes.length})')),
      floatingActionButton: loading
          ? null
          : FloatingActionButton(onPressed: () => edit(), child: const Icon(Icons.add)),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: SearchBar(
                  hintText: 'Search notes',
                  leading: const Icon(Icons.search),
                  onChanged: (v) => setState(() => query = v),
                ),
              ),
              Expanded(
                child: shown.isEmpty
                    ? const Center(child: Text('No notes found'))
                    : ListView.builder(
                        itemCount: shown.length,
                        itemBuilder: (_, i) {
                          final n = shown[i];
                          return ListTile(
                            key: ObjectKey(n),
                            onTap: () => edit(n),
                            leading: Checkbox(
                                value: n.done,
                                onChanged: (v) => change(() => n.done = v!)),
                            title: Text(n.title,
                                style: TextStyle(
                                    decoration: n.done ? TextDecoration.lineThrough : null)),
                            subtitle: Text(
                                '${n.body}\n${n.time.toString().substring(0, 16)}'),
                            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(
                                  tooltip: 'Pin',
                                  icon: Icon(n.pinned ? Icons.push_pin : Icons.push_pin_outlined),
                                  onPressed: () => change(() => n.pinned = !n.pinned)),
                              IconButton(
                                  tooltip: 'Delete',
                                  icon: const Icon(Icons.delete),
                                  onPressed: () => change(() => notes.remove(n))),
                            ]),
                          );
                        }),
              ),
            ]),
    );
  }
}
