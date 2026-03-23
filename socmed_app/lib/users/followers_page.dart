import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';

class FollowersPage extends StatelessWidget {
  final String userId;

  const FollowersPage({super.key, required this.userId});

  /// Build avatar widget handling both asset paths and base64 images
  Widget _buildAvatar(String? profileImage) {
    if (profileImage == null || profileImage.isEmpty) {
      return CircleAvatar(
        backgroundColor: Colors.grey[300],
        child: const Icon(Icons.person),
      );
    }

    // Check if it's a base64 string (starts with common base64 patterns or is long)
    // Asset paths start with "assets/" and contain "/"
    if (profileImage.startsWith('assets/')) {
      // It's an asset path
      return CircleAvatar(
        backgroundColor: Colors.grey[300],
        backgroundImage: AssetImage(profileImage),
        child: null,
      );
    } else {
      // Try base64 decoding
      try {
        return CircleAvatar(
          backgroundColor: Colors.grey[300],
          backgroundImage: MemoryImage(base64Decode(profileImage)),
          child: null,
        );
      } catch (e) {
        // If decoding fails, show default icon
        return CircleAvatar(
          backgroundColor: Colors.grey[300],
          child: const Icon(Icons.person),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Followers")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('followers')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final followers = snapshot.data!.docs;

          if (followers.isEmpty) {
            return const Center(child: Text("No followers yet"));
          }

          return ListView.builder(
            itemCount: followers.length,
            itemBuilder: (context, index) {
              final followerId = followers[index].id;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('users')
                    .doc(followerId)
                    .get(),
                builder: (context, userSnapshot) {
                  if (!userSnapshot.hasData) {
                    return const ListTile(
                      leading: CircleAvatar(child: CircularProgressIndicator()),
                      title: Text("Loading..."),
                    );
                  }

                  if (!userSnapshot.data!.exists) {
                    return const ListTile(
                      leading: Icon(Icons.error),
                      title: Text("User not found"),
                    );
                  }

                  final user = userSnapshot.data!.data() as Map<String, dynamic>;

                  return ListTile(
                    leading: _buildAvatar(user['profileImage']),
                    title: Text(user['name'] ?? "User"),
                    subtitle: Text('@${user['username'] ?? user['name'] ?? "user"}'),
                    onTap: () {
                      // Optional: Navigate to user's profile
                      // Navigator.push(context, MaterialPageRoute(
                      //   builder: (context) => UserProfilePage(userId: followerId),
                      // ));
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}