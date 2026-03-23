import 'package:flutter/material.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {

  bool isPrivate = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
        centerTitle: true,
      ),
      body: ListView(
        children: [

          // 🔒 Account Privacy
          SwitchListTile(
            title: const Text("Account Privacy"),
            subtitle: Text(isPrivate ? "Private Account" : "Public Account"),
            value: isPrivate,
            onChanged: (value) {
              setState(() {
                isPrivate = value;
              });
            },
            secondary: const Icon(Icons.lock_outline),
          ),

          const Divider(),

          // ♿ Accessibility
          ListTile(
            leading: const Icon(Icons.accessibility_new),
            title: const Text("Accessibility"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SimpleSettingsPage(
                    title: "Accessibility",
                  ),
                ),
              );
            },
          ),

          // 🕒 Activity Log
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text("Activity Log"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SimpleSettingsPage(
                    title: "Activity Log",
                  ),
                ),
              );
            },
          ),

          // 🌍 Language & Region
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text("Language & Region"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SimpleSettingsPage(
                    title: "Language & Region",
                  ),
                ),
              );
            },
          ),

          // 👤 Profile Details
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text("Profile Details"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SimpleSettingsPage(
                    title: "Profile Details",
                  ),
                ),
              );
            },
          ),

          // 👨‍👩‍👧 Family Center
          ListTile(
            leading: const Icon(Icons.family_restroom),
            title: const Text("Family Center"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SimpleSettingsPage(
                    title: "Family Center",
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// 🔹 Reusable simple page
class SimpleSettingsPage extends StatelessWidget {
  final String title;

  const SimpleSettingsPage({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        centerTitle: true,
      ),
      body: Center(
        child: Text(
          "$title Page",
          style: const TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}