import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/users/user_profile_page.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();

  List<DocumentSnapshot> _users = []; // Search results
  bool _isSearching = false;           // Loading state

  // ============================================
  // SEARCH FUNCTION
  // Uses Firestore range queries for text search
  // Note: This is a simple prefix search (starts with query)
  void _searchUsers(String query) async {
    // Clear results if query is empty
    if (query.isEmpty) {
      setState(() {
        _users = [];
      });
      return;
    }

    setState(() => _isSearching = true);

    try {
      // ============================================
      // FIRESTORE RANGE QUERY
      // isGreaterThanOrEqualTo: query → starts with query
      // isLessThanOrEqualTo: '$query\uf8ff' → ends before next possible string
      // \uf8ff is a high Unicode character that ensures we get all strings starting with query
      final result = await FirebaseFirestore.instance
          .collection('users')
          .where('name', isGreaterThanOrEqualTo: query)
          .where('name', isLessThanOrEqualTo: '$query\uf8ff')
          .get();

      setState(() {
        _users = result.docs;
      });

    } catch (e) {
      debugPrint("Search error: $e");
    }

    setState(() => _isSearching = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Search"),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 1,
      ),

      body: Column(
        children: [
          /// SEARCH INPUT FIELD
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: _searchUsers, // Trigger search on every keystroke
              decoration: InputDecoration(
                hintText: "Search users...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          /// SEARCH RESULTS
          Expanded(
            child: _isSearching
                ? const Center(child: CircularProgressIndicator())
                : _users.isEmpty
                ? const Center(
              child: Text("No users found"),
            )
                : ListView.builder(
              itemCount: _users.length,
              itemBuilder: (context, index) {
                final user = _users[index];
                final data = user.data() as Map<String, dynamic>;

                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: data['profileImage'] != null &&
                        data['profileImage'] != ""
                        ? NetworkImage(data['profileImage'])
                        : null,
                    child: data['profileImage'] == null ||
                        data['profileImage'] == ""
                        ? const Icon(Icons.person)
                        : null,
                  ),

                  title: Text(data['name'] ?? "No name"),
                  subtitle: Text(data['bio'] ?? ""),

                  trailing: const Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                  ),

                  // Navigate to user's profile on tap
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => UserProfilePage(
                          userId: user.id, // Pass user ID to profile page
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          )
        ],
      ),
    );
  }
}