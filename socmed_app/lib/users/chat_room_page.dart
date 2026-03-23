import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/users/user_profile_page.dart';

/// ChatRoomPage - Instagram-style chat interface with white theme
class ChatRoomPage extends StatefulWidget {
  final String chatId;
  final String otherUserId;
  final String otherUserName;
  final String otherUserImage;

  const ChatRoomPage({
    super.key,
    required this.chatId,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserImage,
  });

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final TextEditingController _messageController = TextEditingController();
  final currentUser = FirebaseAuth.instance.currentUser;
  String? _otherUserProfileImage;
  final ScrollController _scrollController = ScrollController();

  /// Light blue accent color for theme
  final Color _lightBlue = const Color(0xFF90CAF9);
  final Color _darkBlue = const Color(0xFF2196F3);

  @override
  void initState() {
    super.initState();
    _loadOtherUserProfile();
  }

  /// Load other user's profile for real-time updates
  Future<void> _loadOtherUserProfile() async {
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.otherUserId)
        .get();

    if (userDoc.exists) {
      final data = userDoc.data() as Map<String, dynamic>;
      setState(() {
        _otherUserProfileImage = data['profileImage'] ?? '';
      });
    }
  }

  /// Send text message
  Future<void> sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final messageText = _messageController.text.trim();
    _messageController.clear();

    final messageData = {
      "senderId": currentUser!.uid,
      "text": messageText,
      "timestamp": Timestamp.now(),
      "type": "text",
    };

    try {
      await FirebaseFirestore.instance
          .collection("chats")
          .doc(widget.chatId)
          .collection("messages")
          .add(messageData);

      await FirebaseFirestore.instance
          .collection("chats")
          .doc(widget.chatId)
          .set({
        "lastMessage": messageText,
        "lastTime": Timestamp.now(),
        "participants": [currentUser!.uid, widget.otherUserId],
      }, SetOptions(merge: true));
    } catch (e) {
      print("Error sending message: $e");
    }
  }

  /// Navigate to user profile
  void _goToUserProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserProfilePage(userId: widget.otherUserId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      /// White background
      backgroundColor: Colors.white,

      /// App bar matching the image design
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false, /// Remove default back button
        titleSpacing: 0, /// Remove default spacing

        /// Title contains everything: back button + profile + name + buttons
        title: Row(
          children: [
            /// Back button
            IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.black87, size: 20),
              onPressed: () => Navigator.pop(context),
            ),

            /// Profile picture
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(widget.otherUserId)
                  .snapshots(),
              builder: (context, snapshot) {
                String profileImage = _otherUserProfileImage ?? '';
                if (snapshot.hasData && snapshot.data!.exists) {
                  final data = snapshot.data!.data() as Map<String, dynamic>;
                  profileImage = data['profileImage'] ?? '';
                }

                return GestureDetector(
                  onTap: _goToUserProfile,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.grey.shade200,
                    backgroundImage: profileImage.isNotEmpty
                        ? (profileImage.startsWith('assets/')
                        ? AssetImage(profileImage)
                        : NetworkImage(profileImage) as ImageProvider)
                        : null,
                    child: profileImage.isEmpty
                        ? const Icon(Icons.person, size: 20, color: Colors.grey)
                        : null,
                  ),
                );
              },
            ),

            const SizedBox(width: 10),

            /// Name and status
            Expanded( /// Takes available space
              child: GestureDetector(
                onTap: _goToUserProfile,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.otherUserName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      "Active now",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            /// Phone button
            IconButton(
              icon: Icon(Icons.phone, color: _darkBlue),
              onPressed: () {},
            ),

            /// Video button
            IconButton(
              icon: Icon(Icons.videocam, color: _darkBlue),
              onPressed: () {},
            ),
          ],
        ),

        /// Bottom line
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: Colors.grey.shade200,
            height: 1,
          ),
        ),
      ),
      /// Chat body
      body: Column(
        children: [
          /// Messages list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("chats")
                  .doc(widget.chatId)
                  .collection("messages")
                  .orderBy("timestamp", descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text(snapshot.error.toString()));
                }

                if (!snapshot.hasData) {
                  return Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(_darkBlue),
                    ),
                  );
                }

                final messages = snapshot.data!.docs;

                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: _lightBlue.withOpacity(0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Start a conversation with ${widget.otherUserName}",
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data() as Map<String, dynamic>;
                    final isMe = data["senderId"] == currentUser!.uid;
                    final isSharedPost = data['isSharedPost'] == true;
                    final timestamp = data['timestamp'] as Timestamp?;

                    bool showDate = false;
                    if (index < messages.length - 1) {
                      final prevData = messages[index + 1].data() as Map<String, dynamic>;
                      final prevTime = prevData['timestamp'] as Timestamp?;
                      if (timestamp != null && prevTime != null) {
                        showDate = !_isSameDay(timestamp.toDate(), prevTime.toDate());
                      }
                    } else {
                      showDate = true;
                    }

                    return Column(
                      children: [
                        if (showDate && timestamp != null)
                          _buildDateSeparator(timestamp.toDate()),
                        isSharedPost
                            ? _buildSharedPostBubble(data, isMe)
                            : _buildTextBubble(data, isMe, timestamp),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          /// Message input area (Instagram-style from image)
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  /// Camera button
                  IconButton(
                    icon: Icon(Icons.camera_alt_outlined, color: _darkBlue),
                    onPressed: () {},
                  ),

                  /// Gallery button
                  IconButton(
                    icon: Icon(Icons.image_outlined, color: _darkBlue),
                    onPressed: () {},
                  ),

                  /// Text input field
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: TextField(
                        controller: _messageController,
                        maxLines: null,
                        onChanged: (text) => setState(() {}),
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: "Message...",
                          hintStyle: TextStyle(color: Colors.grey.shade500),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          border: InputBorder.none,
                          suffixIcon: IconButton(
                            icon: Icon(Icons.emoji_emotions_outlined,
                                color: Colors.grey.shade500),
                            onPressed: () {},
                          ),
                        ),
                      ),
                    ),
                  ),

                  /// Send or Like button
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _messageController.text.isEmpty
                        ? IconButton(
                      icon: Icon(Icons.favorite_border, color: _darkBlue),
                      onPressed: () {
                        _messageController.text = "❤️";
                        sendMessage();
                      },
                    )
                        : GestureDetector(
                      onTap: sendMessage,
                      child: Container(
                        margin: const EdgeInsets.only(left: 4),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _darkBlue,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.send,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build date separator
  Widget _buildDateSeparator(DateTime date) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _formatDate(date),
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  /// Format date
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateToCheck = DateTime(date.year, date.month, date.day);

    if (dateToCheck == today) {
      return "Today";
    } else if (dateToCheck == today.subtract(const Duration(days: 1))) {
      return "Yesterday";
    } else {
      return "${date.day}/${date.month}/${date.year}";
    }
  }

  /// Check same day
  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Build shared post bubble
  Widget _buildSharedPostBubble(Map<String, dynamic> data, bool isMe) {
    final shareData = data['shareData'] as Map<String, dynamic>?;
    String? imageAsset = shareData?['imageAsset'];
    String? imageUrl = shareData?['imageUrl'];
    String caption = shareData?['caption'] ?? 'Shared post';
    String postOwner = shareData?['postOwner'] ?? 'Unknown';
    String originalPostId = shareData?['originalPostId'] ?? '';

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onTap: () => _viewSharedPost(originalPostId),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 260),
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isMe ? _darkBlue : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(16),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (imageAsset != null || imageUrl != null)
                  SizedBox(
                    height: 140,
                    width: double.infinity,
                    child: imageAsset != null
                        ? Image.asset(imageAsset, fit: BoxFit.cover)
                        : Image.network(imageUrl!, fit: BoxFit.cover),
                  ),
                Container(
                  padding: const EdgeInsets.all(12),
                  color: isMe ? _darkBlue : Colors.grey.shade100,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.share, size: 14,
                              color: isMe ? Colors.white70 : Colors.grey.shade600),
                          const SizedBox(width: 4),
                          Text("Shared post",
                              style: TextStyle(
                                fontSize: 11,
                                color: isMe ? Colors.white70 : Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                              )),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text("@$postOwner",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isMe ? Colors.white : Colors.black87,
                          )),
                      const SizedBox(height: 4),
                      Text(caption,
                        style: TextStyle(
                          fontSize: 13,
                          color: isMe ? Colors.white.withOpacity(0.9) : Colors.black87,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Build text message bubble
  Widget _buildTextBubble(Map<String, dynamic> data, bool isMe, Timestamp? timestamp) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? _darkBlue : Colors.grey.shade100,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(data["text"],
                style: TextStyle(
                  fontSize: 15,
                  color: isMe ? Colors.white : Colors.black87,
                  height: 1.2,
                )),
            if (timestamp != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(_formatTime(timestamp.toDate()),
                    style: TextStyle(
                      fontSize: 10,
                      color: isMe ? Colors.white70 : Colors.grey.shade500,
                    )),
              ),
          ],
        ),
      ),
    );
  }

  /// Format time
  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return "$hour:$minute";
  }

  /// View shared post
  void _viewSharedPost(String postId) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("View post: $postId"), backgroundColor: _darkBlue),
    );
  }
}