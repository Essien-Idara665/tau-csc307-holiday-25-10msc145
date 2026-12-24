import 'package:flutter/material.dart';

void main() => runApp(const ProfileApp());

class ProfileApp extends StatefulWidget {
  const ProfileApp({super.key});
  @override
  State<ProfileApp> createState() => _ProfileAppState();
}

class _ProfileAppState extends State<ProfileApp> {
  bool isDark = false;

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF00695C);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: seed),
      darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: Scaffold(
        appBar: AppBar(title: const Text('Student ID')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 56,
                child: Text('EIE', style: TextStyle(fontSize: 32)),
              ),
              const SizedBox(height: 12),
              const Text('Essien Idara Edem',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const Text('25/10MSC145'),
              const SizedBox(height: 16),
              // EDIT these with your real details
              section([
                row(Icons.school, 'Department', 'Computer Science'),
                row(Icons.stairs, 'Level', '300 Level'),
                row(Icons.person, 'Bio', 'Smartly working HARD.'),
              ]),
              section([
                row(Icons.email, 'Email', 'essien.idara.3091@st.tau.edu.ng'),
                row(Icons.phone, 'Phone', '+234 8106473705'),
                row(Icons.code, 'GitHub', 'github.com/Essien-Idara665'),
              ]),
              SwitchListTile(
                title: const Text('Dark mode'),
                value: isDark,
                onChanged: (v) => setState(() => isDark = v),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget section(List<Widget> children) =>
      Card(child: Column(children: children));

  Widget row(IconData icon, String label, String value) =>
      ListTile(leading: Icon(icon), title: Text(value), subtitle: Text(label));
}
