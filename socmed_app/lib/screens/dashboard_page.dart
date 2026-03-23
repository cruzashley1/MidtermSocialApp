import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/screens/profile_page.dart';
import '/screens/home_page.dart';
import '/screens/search_page.dart';
import '/screens/activity_page.dart';
import '/screens/message_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const HomePage(),
    const SearchPage(),
    const MessagePage(),
    const ActivityPage(),
    const ProfilePage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  /// Stream to check for unread notifications
  Stream<int> _unreadNotificationsCount() {
    final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return Stream.value(0);

    return FirebaseFirestore.instance
        .collection('notifications')
        .where('receiverId', isEqualTo: currentUserId)
        .where('read', isEqualTo: false)  // Only count unread
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: StreamBuilder<int>(
        stream: _unreadNotificationsCount(),
        builder: (context, snapshot) {
          final int unreadCount = snapshot.data ?? 0;
          final bool hasUnread = unreadCount > 0;

          return BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: _onItemTapped,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: Colors.blue,
            unselectedItemColor: Colors.grey,
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.home),
                label: "",
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.search),
                label: "",
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.send),
                label: "",
              ),
              // 🔴 Activity icon with badge
              BottomNavigationBarItem(
                icon: hasUnread
                    ? Badge(
                  label: unreadCount > 99 ? const Text('99+') : Text('$unreadCount'),
                  child: const Icon(Icons.favorite),
                )
                    : const Icon(Icons.favorite),
                label: "",
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.person),
                label: "",
              ),
            ],
          );
        },
      ),
    );
  }
}