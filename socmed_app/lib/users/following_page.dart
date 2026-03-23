import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';

class FollowingPage extends StatelessWidget {
  final String userId;

  const FollowingPage({super.key, required this.userId});

  /// Build avatar widget handling both asset paths and base64 images
  Widget _buildAvatar(String? profileImage) {
    if (profileImage == null || profileImage.isEmpty) {
      return CircleAvatar(
        backgroundColor: Colors.grey[300],
        child: const Icon(Icons.person),
      );
    }

    if (profileImage.startsWith('assets/')) {
      return CircleAvatar(
        backgroundColor: Colors.grey[300],
        backgroundImage: AssetImage(profileImage),
        child: null,
      );
    } else {
      try {
        return CircleAvatar(
          backgroundColor: Colors.grey[300],
          backgroundImage: MemoryImage(base64Decode(profileImage)),
          child: null,
        );
      } catch (e) {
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
      appBar: AppBar(title: const Text("Following")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('following')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final following = snapshot.data!.docs;

          if (following.isEmpty) {
            return const Center(child: Text("Not following anyone"));
          }

          return ListView.builder(
            itemCount: following.length,
            itemBuilder: (context, index) {
              final followingId = following[index].id;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('users')
                    .doc(followingId)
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