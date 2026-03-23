import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/users/chat_room_page.dart';

/// MessagePage - Displays list of user's chat conversations
/// Shows other user's profile, name, last message, and timestamp
class MessagePage extends StatefulWidget {
  const MessagePage({super.key});

  @override
  State<MessagePage> createState() => _MessagePageState();
}

class _MessagePageState extends State<MessagePage> {
  /// Controller for search text field
  final TextEditingController _searchController = TextEditingController();

  /// Current search query to filter chats
  String _searchQuery = "";

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Format timestamp to readable time (e.g., "2:30 PM" or "Yesterday")
  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) return "";

    final date = timestamp.toDate();
    final now = DateTime.now();
    final diff = now.difference(date);

    /// Show time for today
    if (diff.inDays == 0) {
      return "${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
    }
    /// Show "Yesterday" for yesterday
    else if (diff.inDays == 1) {
      return "Yesterday";
    }
    /// Show date for older messages
    else {
      return "${date.month}/${date.day}";
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          "Messages",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),

      body: Column(
        children: [
          /// 🔍 SEARCH BAR - Now functional with onChanged
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              /// Update search query when user types
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase().trim();
                });
              },
              decoration: InputDecoration(
                hintText: "Search",
                prefixIcon: const Icon(Icons.search),
                /// Clear button appears when typing
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = "";
                    });
                  },
                )
                    : null,
                filled: true,
                fillColor: Colors.grey[200],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          /// 💬 CHAT LIST FROM FIRESTORE
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("chats")
                  .where("participants", arrayContains: currentUser!.uid)
                  .orderBy("lastTime", descending: true)
                  .snapshots(),

              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text(snapshot.error.toString()));
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final chats = snapshot.data!.docs;

                if (chats.isEmpty) {
                  return const Center(
                    child: Text("No conversations yet"),
                  );
                }

                return ListView.builder(
                  itemCount: chats.length,
                  itemBuilder: (context, index) {
                    final chat = chats[index];
                    final data = chat.data() as Map<String, dynamic>;

                    final participants = List<String>.from(data["participants"]);

                    /// Get other user id (the one that's not current user)
                    final otherUserId = participants.firstWhere(
                          (id) => id != currentUser.uid,
                    );

                    return FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance
                          .collection("users")
                          .doc(otherUserId)
                          .get(),

                      builder: (context, userSnapshot) {
                        if (!userSnapshot.hasData) {
                          return const SizedBox.shrink(); /// Empty space while loading
                        }

                        final userData = userSnapshot.data!.data() as Map<String, dynamic>;

                        /// Get user info for filtering and display
                        final String userName = userData["name"] ?? "User";
                        final String lastMessage = data["lastMessage"] ?? "";
                        final String profileImage = userData["profileImage"] ?? "";

                        /// 🔍 FILTER: Skip if doesn't match search query
                        /// Checks if username or last message contains search text
                        if (_searchQuery.isNotEmpty) {
                          final nameMatch = userName.toLowerCase().contains(_searchQuery);
                          final messageMatch = lastMessage.toLowerCase().contains(_searchQuery);
                          if (!nameMatch && !messageMatch) {
                            return const SizedBox.shrink(); /// Hide this item
                          }
                        }

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundImage: profileImage.isNotEmpty
                                ? NetworkImage(profileImage)
                                : null,
                            child: profileImage.isEmpty
                                ? const Icon(Icons.person)
                                : null,
                          ),

                          title: Text(
                            userName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),

                          subtitle: Text(
                            lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),

                          /// ✅ FIXED: Proper time formatting instead of raw hour number
                          trailing: Text(
                            _formatTime(data["lastTime"] as Timestamp?),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),

                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatRoomPage(
                                  chatId: chat.id,
                                  otherUserId: otherUserId,
                                  otherUserName: userName,
                                  otherUserImage: profileImage,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}