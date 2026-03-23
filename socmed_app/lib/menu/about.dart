import 'package:flutter/material.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("About"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            // 🔵 APP LOGO
            Image.asset(
              'assets/images/pixie.png',
              height: 120,
            ),

            const SizedBox(height: 20),

            // 🔵 APP NAME
            const Text(
              "Pixie",
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              "Version 1.0.0",
              style: TextStyle(
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              "Pixie is a social media platform where users can share photos, "
                  "post stories, connect with friends, and express themselves creatively.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15),
            ),

            const SizedBox(height: 40),

            const Divider(),

            const SizedBox(height: 15),

            const Text(
              "Developed by",
              style: TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 5),

            const Text(
              "Ashley Eunice & Ranzie Kirth ",
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              "BS Information Technology",
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}