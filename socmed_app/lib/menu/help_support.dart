import 'package:flutter/material.dart';

class HelpSupportPage extends StatefulWidget {
  const HelpSupportPage({super.key});

  @override
  State<HelpSupportPage> createState() => _HelpSupportPageState();
}

class _HelpSupportPageState extends State<HelpSupportPage> {

  final TextEditingController messageController = TextEditingController();

  void sendMessage() {
    if (messageController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter your concern.")),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Message Sent"),
        content: const Text(
          "Thank you for contacting Pixie Support. "
              "We will get back to you soon.",
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              messageController.clear();
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Help & Support"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // 🔹 FAQ SECTION
            const Text(
              "Frequently Asked Questions",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            ExpansionTile(
              title: const Text("How do I reset my password?"),
              children: const [
                Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    "Go to Settings > Profile Details and select reset password.",
                  ),
                )
              ],
            ),

            ExpansionTile(
              title: const Text("How do I make my account private?"),
              children: const [
                Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    "Go to Settings and enable Account Privacy.",
                  ),
                )
              ],
            ),

            ExpansionTile(
              title: const Text("How do I delete a post?"),
              children: const [
                Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    "Open the post and tap the three dots to delete it.",
                  ),
                )
              ],
            ),

            const SizedBox(height: 30),

            const Divider(),

            const SizedBox(height: 20),

            // 🔹 CONTACT FORM
            const Text(
              "Contact Support",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: messageController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: "Describe your issue...",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: sendMessage,
                child: const Text("Send Message"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}