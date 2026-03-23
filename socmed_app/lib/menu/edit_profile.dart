import 'package:flutter/material.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {

  final TextEditingController nameController =
  TextEditingController(text: "imsoashim");

  final TextEditingController bioController =
  TextEditingController(text: "New User");

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Profile"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [

            // 🔵 Profile Picture
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                const CircleAvatar(
                  radius: 55,
                  backgroundImage:
                  AssetImage('assets/images/profile.jpg'),
                ),
                CircleAvatar(
                  backgroundColor: Colors.blue,
                  radius: 18,
                  child: const Icon(
                    Icons.camera_alt,
                    size: 18,
                    color: Colors.white,
                  ),
                )
              ],
            ),

            const SizedBox(height: 30),

            // 🔵 Name Field
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: "Name",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            // 🔵 Bio Field
            TextField(
              controller: bioController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: "Bio",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 30),

            // 🔵 Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {

                  // For now just go back
                  Navigator.pop(context);

                },
                child: const Text("Save Changes"),
              ),
            )
          ],
        ),
      ),
    );
  }
}