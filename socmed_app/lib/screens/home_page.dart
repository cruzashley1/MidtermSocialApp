import 'package:flutter/material.dart';
import '/screens/create_post_page.dart';
import '/users/user_profile_page.dart';
import '/users/chat_room_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// HomePage - Main feed showing all posts from Firestore
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(
        children: [
          /// App header with logo and create post button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Pixie",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CreatePostPage(),
                      ),
                    );
                  },
                  child: const Icon(Icons.add),
                ),
              ],
            ),
          ),

          const Divider(),

          /// Stream of all posts ordered by newest first
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('posts')
                .orderBy('timestamp', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text("No Posts Yet"),
                  ),
                );
              }

              final posts = snapshot.data!.docs;

              return Column(
                children: posts.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;

                  return PostCard(
                    postId: doc.id,
                    userId: data['userId'] ?? "",
                    username: data['username'] ?? "User",
                    postImageAsset: data['imageAsset'],
                    postImageUrl: data['imageUrl'],
                    caption: data['caption'] ?? "",
                    likes: List<String>.from(data['likes'] ?? []),
                    timestamp: data['timestamp'],
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// PostCard - Individual post widget with like, comment, share functionality
class PostCard extends StatefulWidget {
  final String postId;
  final String userId;
  final String username;
  final String? postImageAsset;
  final String? postImageUrl;
  final String caption;
  final List<String> likes;
  final Timestamp? timestamp;

  const PostCard({
    super.key,
    required this.postId,
    required this.userId,
    required this.username,
    this.postImageAsset,
    this.postImageUrl,
    required this.caption,
    required this.likes,
    this.timestamp,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool _isLiking = false;

  /// Check if current user has liked this post
  bool get isLiked {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return false;
    return widget.likes.contains(currentUser.uid);
  }

  /// Toggle like status and create notification
  Future<void> _toggleLike() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    if (_isLiking) return;
    setState(() => _isLiking = true);

    try {
      final postRef = FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId);

      if (isLiked) {
        await postRef.update({
          'likes': FieldValue.arrayRemove([currentUser.uid])
        });
      } else {
        await postRef.update({
          'likes': FieldValue.arrayUnion([currentUser.uid])
        });

        if (currentUser.uid != widget.userId) {
          await _createNotification();
        }
      }
    } catch (e) {
      print("Like error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      setState(() => _isLiking = false);
    }
  }

  /// Create like notification for post owner
  Future<void> _createNotification() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'type': 'like',
        'postId': widget.postId,
        'senderId': currentUser.uid,
        'senderName': currentUser.displayName ?? 'Someone',
        'receiverId': widget.userId,
        'message': '${currentUser.displayName ?? 'Someone'} liked your post',
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });
    } catch (e) {
      print("Notification error: $e");
    }
  }

  /// Format like count text
  String get _likeText {
    final count = widget.likes.length;
    if (count == 0) return "No likes yet";
    if (count == 1) return "Liked by 1 person";
    return "Liked by $count people";
  }

  /// Navigate to user's profile page
  void _goToUserProfile(BuildContext context) {
    if (widget.userId.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserProfilePage(userId: widget.userId),
      ),
    );
  }

  /// Open comments bottom sheet
  void _showComments(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => CommentsBottomSheet(
        postId: widget.postId,
        postOwnerId: widget.userId,
      ),
    );
  }

  /// Open share dialog to send post to mutual followers
  void _showShareDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => SharePostDialog(
        postId: widget.postId,
        postImageAsset: widget.postImageAsset,
        postImageUrl: widget.postImageUrl,
        caption: widget.caption,
        username: widget.username,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// Header with real-time profile image from users collection
        StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(widget.userId)
              .snapshots(),
          builder: (context, userSnapshot) {
            String profileImage = '';
            String displayName = widget.username;

            if (userSnapshot.hasData && userSnapshot.data!.exists) {
              final userData = userSnapshot.data!.data() as Map<String, dynamic>;
              profileImage = userData['profileImage'] ?? '';
              displayName = userData['name'] ?? widget.username;
            }

            return ListTile(
              leading: GestureDetector(
                onTap: () => _goToUserProfile(context),
                child: CircleAvatar(
                  backgroundImage: _getProfileImageProvider(profileImage),
                  child: profileImage.isEmpty ? const Icon(Icons.person) : null,
                ),
              ),
              title: GestureDetector(
                onTap: () => _goToUserProfile(context),
                child: Text(
                  displayName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              trailing: const Icon(Icons.more_vert),
            );
          },
        ),

        /// Post image (asset or URL)
        _buildPostImage(),

        const SizedBox(height: 8),

        /// Action buttons row (like, comment, share, bookmark)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              /// Like button with animation
              GestureDetector(
                onTap: _toggleLike,
                child: AnimatedScale(
                  scale: _isLiking ? 0.8 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    color: isLiked ? Colors.red : Colors.black,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(width: 15),

              /// Comment button
              GestureDetector(
                onTap: () => _showComments(context),
                child: const Icon(Icons.chat_bubble_outline, size: 28),
              ),
              const SizedBox(width: 15),

              /// Share button
              GestureDetector(
                onTap: () => _showShareDialog(context),
                child: const Icon(Icons.send, size: 28),
              ),
              const Spacer(),
              const Icon(Icons.bookmark_border, size: 28),
            ],
          ),
        ),

        const SizedBox(height: 8),

        /// Like count text
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            _likeText,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),

        const SizedBox(height: 5),

        /// Caption with username
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: RichText(
            text: TextSpan(
              style: const TextStyle(color: Colors.black),
              children: [
                TextSpan(
                  text: "${widget.username} ",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(text: widget.caption),
              ],
            ),
          ),
        ),

        const SizedBox(height: 15),
      ],
    );
  }

  /// Get image provider based on asset or URL
  ImageProvider? _getProfileImageProvider(String profileImage) {
    if (profileImage.isEmpty) return null;
    if (profileImage.startsWith('assets/')) {
      return AssetImage(profileImage);
    }
    return NetworkImage(profileImage);
  }

  /// Build post image widget (asset or network)
  Widget _buildPostImage() {
    if (widget.postImageAsset != null && widget.postImageAsset!.isNotEmpty) {
      return Image.asset(
        widget.postImageAsset!,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: 200,
            color: Colors.grey[300],
            child: const Center(child: Icon(Icons.broken_image)),
          );
        },
      );
    } else if (widget.postImageUrl != null && widget.postImageUrl!.isNotEmpty) {
      return Image.network(
        widget.postImageUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            height: 200,
            color: Colors.grey[200],
            child: const Center(child: CircularProgressIndicator()),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
              height: 200,
              color: Colors.grey[300],
              child: const Center(child: Icon(Icons.broken_image)));
        },
      );
    } else {
      return const SizedBox();
    }
  }
}

/// CommentsBottomSheet - Shows all comments and allows adding new ones
class CommentsBottomSheet extends StatefulWidget {
  final String postId;
  final String postOwnerId;

  const CommentsBottomSheet({
    super.key,
    required this.postId,
    required this.postOwnerId,
  });

  @override
  State<CommentsBottomSheet> createState() => _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends State<CommentsBottomSheet> {
  final TextEditingController _commentController = TextEditingController();
  bool _isPosting = false;

  /// Add new comment and notify post owner
  Future<void> _addComment() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isPosting = true);

    try {
      await FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .collection('comments')
          .add({
        'userId': currentUser.uid,
        'username': currentUser.displayName ?? 'Anonymous',
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (currentUser.uid != widget.postOwnerId) {
        await FirebaseFirestore.instance.collection('notifications').add({
          'type': 'comment',
          'postId': widget.postId,
          'senderId': currentUser.uid,
          'senderName': currentUser.displayName ?? 'Someone',
          'receiverId': widget.postOwnerId,
          'message': '${currentUser.displayName ?? 'Someone'} commented on your post',
          'createdAt': FieldValue.serverTimestamp(),
          'read': false,
        });
      }

      _commentController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      setState(() => _isPosting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          /// Drag handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            "Comments",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Divider(),

          /// List of comments
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .doc(widget.postId)
                  .collection('comments')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final comments = snapshot.data!.docs;

                if (comments.isEmpty) {
                  return const Center(
                    child: Text(
                      "No comments yet\nBe the first to comment!",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    final comment = comments[index].data() as Map<String, dynamic>;

                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          (comment['username'] ?? 'U')[0].toUpperCase(),
                        ),
                      ),
                      title: Text(
                        comment['username'] ?? 'Unknown',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(comment['text'] ?? ''),
                    );
                  },
                );
              },
            ),
          ),

          /// Comment input field
          SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: const InputDecoration(
                      hintText: "Add a comment...",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(25)),
                      ),
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _isPosting
                    ? const CircularProgressIndicator()
                    : IconButton(
                  onPressed: _addComment,
                  icon: const Icon(Icons.send, color: Colors.blue),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }
}

/// SharePostDialog - Shows mutual followers to share post with
class SharePostDialog extends StatefulWidget {
  final String postId;
  final String? postImageAsset;
  final String? postImageUrl;
  final String caption;
  final String username;

  const SharePostDialog({
    super.key,
    required this.postId,
    this.postImageAsset,
    this.postImageUrl,
    required this.caption,
    required this.username,
  });

  @override
  State<SharePostDialog> createState() => _SharePostDialogState();
}

class _SharePostDialogState extends State<SharePostDialog> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _mutualUsers = [];

  @override
  void initState() {
    super.initState();
    _loadMutualUsers();
  }

  /// Load users who follow each other (mutual connection)
  Future<void> _loadMutualUsers() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    try {
      final followingSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .collection('following')
          .get();

      final followingIds = followingSnapshot.docs.map((d) => d.id).toList();

      final followersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .collection('followers')
          .get();

      final followerIds = followersSnapshot.docs.map((d) => d.id).toList();

      final mutualIds = followingIds.where((id) => followerIds.contains(id)).toList();

      final mutualUsers = <Map<String, dynamic>>[];
      for (final userId in mutualIds) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();

        if (userDoc.exists) {
          mutualUsers.add({
            'id': userId,
            ...userDoc.data() as Map<String, dynamic>,
          });
        }
      }

      setState(() {
        _mutualUsers = mutualUsers;
        _isLoading = false;
      });
    } catch (e) {
      print("Error loading mutual users: $e");
      setState(() => _isLoading = false);
    }
  }

  /// Send post to selected user's chat
  Future<void> _sendToUser(String otherUserId, String otherUserName) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    Navigator.pop(context);

    List<String> ids = [currentUser.uid, otherUserId];
    ids.sort();
    String chatId = ids.join("_");

    /// Structured data for shared post
    Map<String, dynamic> shareData = {
      'type': 'shared_post',
      'originalPostId': widget.postId,
      'sharedBy': currentUser.displayName ?? 'Someone',
      'postOwner': widget.username,
      'caption': widget.caption,
      'imageAsset': widget.postImageAsset,
      'imageUrl': widget.postImageUrl,
      'timestamp': DateTime.now().toIso8601String(),
    };

    String displayText = "📤 Shared post by @${widget.username}\n\n${widget.caption}";

    try {
      final chatRef = FirebaseFirestore.instance.collection('chats').doc(chatId);
      final chatDoc = await chatRef.get();

      if (!chatDoc.exists) {
        await chatRef.set({
          'users': [currentUser.uid, otherUserId],
          'lastMessage': '',
          'lastTime': Timestamp.now(),
        });
      }

      await chatRef.collection('messages').add({
        'senderId': currentUser.uid,
        'text': displayText,
        'shareData': shareData,
        'timestamp': Timestamp.now(),
        'isSharedPost': true,
        'originalPostId': widget.postId,
      });

      await chatRef.update({
        'lastMessage': displayText,
        'lastTime': Timestamp.now(),
      });

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatRoomPage(
            chatId: chatId,
            otherUserId: otherUserId,
            otherUserName: otherUserName,
            otherUserImage: '',
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error sharing: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Share to"),
      content: SizedBox(
        width: double.maxFinite,
        height: 300,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _mutualUsers.isEmpty
            ? const Center(
          child: Text(
            "No mutual followers\nFollow someone who follows you to share posts",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        )
            : ListView.builder(
          itemCount: _mutualUsers.length,
          itemBuilder: (context, index) {
            final user = _mutualUsers[index];
            final userId = user['id'] as String;
            final name = user['name'] ?? 'Unknown';
            final profileImage = user['profileImage'] ?? '';

            return ListTile(
              leading: CircleAvatar(
                backgroundImage: profileImage.isNotEmpty
                    ? (profileImage.startsWith('assets/')
                    ? AssetImage(profileImage)
                    : NetworkImage(profileImage) as ImageProvider)
                    : null,
                child: profileImage.isEmpty
                    ? const Icon(Icons.person)
                    : null,
              ),
              title: Text(name),
              trailing: ElevatedButton(
                onPressed: () => _sendToUser(userId, name),
                child: const Text("Send"),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
      ],
    );
  }
}