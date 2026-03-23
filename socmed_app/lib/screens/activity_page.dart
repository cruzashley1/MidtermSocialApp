import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/users/user_profile_page.dart';
import '/screens/post_detail_page.dart';

class ActivityPage extends StatelessWidget {
  const ActivityPage({super.key});

  /// Convert Firestore Timestamp to readable "time ago" string
  String _timeAgo(Timestamp timestamp) {
    final DateTime time = timestamp.toDate();
    final Duration diff = DateTime.now().difference(time);

    if (diff.inMinutes < 1) {
      return "Just now";
    } else if (diff.inMinutes < 60) {
      return "${diff.inMinutes}m ago";
    } else if (diff.inHours < 24) {
      return "${diff.inHours}h ago";
    } else {
      return "${diff.inDays}d ago";
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        title: const Text(
          "Activity",
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.black87),
      ),

      body: currentUserId == null
          ? const Center(child: Text("User not logged in"))
          : StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('receiverId', isEqualTo: currentUserId)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No notifications yet"));
          }

          final notifications = snapshot.data!.docs;

          return ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final doc = notifications[index];
              final data = doc.data() as Map<String, dynamic>;
              final type = data['type'] ?? 'unknown';

              return _buildNotificationTile(context, data, type, doc.id);
            },
          );
        },
      ),
    );
  }

  /// Build notification list tile with icon, message, and click handler
  /// [docId] is the Firestore document ID used to mark as read
  Widget _buildNotificationTile(BuildContext context, Map<String, dynamic> data, String type, String docId) {
    final bool isRead = data['read'] == true;

    // Determine icon and color based on notification type
    IconData icon;
    Color color;

    switch (type) {
      case 'like':
        icon = Icons.favorite;
        color = Colors.redAccent;
        break;
      case 'comment':
        icon = Icons.comment;
        color = Colors.blue;
        break;
      case 'follow':
        icon = Icons.person_add;
        color = Colors.green;
        break;
      default:
        icon = Icons.notifications;
        color = Colors.grey;
    }

    return ListTile(
      /// Handle tap - navigate based on notification type
      onTap: () => _handleNotificationTap(context, data, type, docId),

      leading: CircleAvatar(
        backgroundColor: color,
        child: Icon(icon, color: Colors.white),
      ),

      title: Text(
        data['message'] ?? "Notification",
        style: TextStyle(
          fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
        ),
      ),

      subtitle: data['createdAt'] != null
          ? Text(
        _timeAgo(data['createdAt'] as Timestamp),
        style: const TextStyle(fontSize: 12),
      )
          : null,

      /// Show blue dot if notification is unread
      trailing: isRead
          ? null
          : Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: Colors.blue,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  /// Handle notification tap - navigate to appropriate page based on type
  /// [docId] is the notification document ID to mark as read
  void _handleNotificationTap(BuildContext context, Map<String, dynamic> data, String type, String docId) {
    final String? senderId = data['senderId'];
    final String? postId = data['postId'];

    // Mark as read first using the document ID
    _markAsRead(docId);

    switch (type) {
      case 'like':
      case 'comment':
      /// Navigate to full post detail page when post is liked or commented
        if (postId != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PostDetailPage(
                postId: postId,
                /// If comment notification, pass commentId to highlight it
                highlightCommentId: type == 'comment' ? data['commentId'] : null,
              ),
            ),
          );
        }
        break;

      case 'follow':
      /// Navigate to follower's profile page
        if (senderId != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => UserProfilePage(userId: senderId),
            ),
          );
        }
        break;
    }
  }

  /// Mark notification as read in Firestore
  Future<void> _markAsRead(String notificationId) async {
    if (notificationId.isEmpty) return;

    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({'read': true});
    } catch (e) {
      print("Error marking as read: $e");
    }
  }
}