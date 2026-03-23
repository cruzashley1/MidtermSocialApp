import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/users/user_profile_page.dart';
import '/users/chat_room_page.dart';

/// PostDetailPage - Full screen view of a single post with all interactions
/// Shows post image, caption, likes, comments, and allows full interaction
class PostDetailPage extends StatefulWidget {
  final String postId;
  final String? highlightCommentId; // Optional: scroll to specific comment

  const PostDetailPage({
    super.key,
    required this.postId,
    this.highlightCommentId,
  });

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLiking = false;
  bool _isPostingComment = false;

  /// Get current logged in user
  User? get currentUser => FirebaseAuth.instance.currentUser;

  @override
  void dispose() {
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Toggle like/unlike on the post
  /// Creates notification when liking someone else's post
  Future<void> _toggleLike(Map<String, dynamic> postData, String postOwnerId) async {
    if (currentUser == null || _isLiking) return;

    setState(() => _isLiking = true);

    try {
      final postRef = FirebaseFirestore.instance.collection('posts').doc(widget.postId);
      final List<String> likes = List<String>.from(postData['likes'] ?? []);
      final bool isLiked = likes.contains(currentUser!.uid);

      if (isLiked) {
        /// Unlike: remove user from likes array
        await postRef.update({
          'likes': FieldValue.arrayRemove([currentUser!.uid])
        });
      } else {
        /// Like: add user to likes array
        await postRef.update({
          'likes': FieldValue.arrayUnion([currentUser!.uid])
        });

        /// Create notification only if liking someone else's post
        if (currentUser!.uid != postOwnerId) {
          await _createLikeNotification(postOwnerId);
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      setState(() => _isLiking = false);
    }
  }

  /// Create notification when someone likes the post
  /// Stores in Firestore notifications collection for activity feed
  Future<void> _createLikeNotification(String postOwnerId) async {
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'type': 'like',
        'postId': widget.postId,
        'senderId': currentUser!.uid,
        'senderName': currentUser!.displayName ?? 'Someone',
        'receiverId': postOwnerId,
        'message': '${currentUser!.displayName ?? 'Someone'} liked your post',
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });
    } catch (e) {
      print("Notification error: $e");
    }
  }

  /// Add new comment to the post
  /// Creates notification for post owner if not commenting on own post
  Future<void> _addComment(String postOwnerId) async {
    final text = _commentController.text.trim();
    if (text.isEmpty || currentUser == null || _isPostingComment) return;

    setState(() => _isPostingComment = true);

    try {
      /// Add comment to Firestore subcollection under the post
      await FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .collection('comments')
          .add({
        'userId': currentUser!.uid,
        'username': currentUser!.displayName ?? 'Anonymous',
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
      });

      /// Create notification for post owner (if not commenting on own post)
      if (currentUser!.uid != postOwnerId) {
        await FirebaseFirestore.instance.collection('notifications').add({
          'type': 'comment',
          'postId': widget.postId,
          'senderId': currentUser!.uid,
          'senderName': currentUser!.displayName ?? 'Someone',
          'receiverId': postOwnerId,
          'message': '${currentUser!.displayName ?? 'Someone'} commented on your post',
          'createdAt': FieldValue.serverTimestamp(),
          'read': false,
        });
      }

      _commentController.clear();

      /// Scroll to bottom to show new comment after a short delay
      Future.delayed(const Duration(milliseconds: 300), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error posting comment: $e")),
      );
    } finally {
      setState(() => _isPostingComment = false);
    }
  }

  /// Open share dialog to send post to mutual followers
  void _showShareDialog(Map<String, dynamic> postData, String username) {
    showDialog(
      context: context,
      builder: (context) => ShareDialog(
        postId: widget.postId,
        postImageAsset: postData['imageAsset'],
        postImageUrl: postData['imageUrl'],
        caption: postData['caption'] ?? '',
        username: username,
      ),
    );
  }

  /// Navigate to user's profile page
  void _goToUserProfile(String userId) {
    if (userId.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserProfilePage(userId: userId),
      ),
    );
  }

  /// Format like count text for display (e.g., "Liked by 5 people")
  String _formatLikeText(int count) {
    if (count == 0) return "No likes yet";
    if (count == 1) return "Liked by 1 person";
    return "Liked by $count people";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      /// Disable default resize so we handle keyboard manually with AnimatedPadding
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text(
          'Post',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        /// Real-time stream of post data from Firestore
        stream: FirebaseFirestore.instance
            .collection('posts')
            .doc(widget.postId)
            .snapshots(),
        builder: (context, postSnapshot) {
          if (!postSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!postSnapshot.data!.exists) {
            return const Center(child: Text("Post not found"));
          }

          final postData = postSnapshot.data!.data() as Map<String, dynamic>;
          final String userId = postData['userId'] ?? '';
          final String username = postData['username'] ?? 'User';
          final String caption = postData['caption'] ?? '';
          final String? imageAsset = postData['imageAsset'];
          final String? imageUrl = postData['imageUrl'];
          final List<String> likes = List<String>.from(postData['likes'] ?? []);
          final bool isLiked = currentUser != null && likes.contains(currentUser!.uid);

          return SingleChildScrollView(
            controller: _scrollController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// User header with profile info
                _buildUserHeader(userId, username),

                /// Post image (full width)
                _buildPostImage(imageAsset, imageUrl),

                /// Action buttons: Like, Comment, Share, Bookmark
                _buildActionButtons(postData, userId, isLiked, likes.length),

                /// Like count text
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    _formatLikeText(likes.length),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),

                const SizedBox(height: 8),

                /// Caption section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(color: Colors.black, fontSize: 14),
                      children: [
                        TextSpan(
                          text: "$username ",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        TextSpan(text: caption),
                      ],
                    ),
                  ),
                ),

                const Divider(height: 32),

                /// Comments section header
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    "Comments",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),

                const SizedBox(height: 8),

                /// List of all comments
                _buildCommentsList(),

                /// Extra space so comments don't get hidden behind bottom input
                const SizedBox(height: 80),
              ],
            ),
          );
        },
      ),

      /// Bottom comment input field with keyboard animation fix
      bottomNavigationBar: _buildCommentInput(),
    );
  }

  /// Build user header with avatar and username
  /// Uses StreamBuilder to get real-time profile updates
  Widget _buildUserHeader(String userId, String username) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(userId).snapshots(),
      builder: (context, userSnapshot) {
        String profileImage = '';
        String displayName = username;

        if (userSnapshot.hasData && userSnapshot.data!.exists) {
          final userData = userSnapshot.data!.data() as Map<String, dynamic>;
          profileImage = userData['profileImage'] ?? '';
          displayName = userData['name'] ?? username;
        }

        return ListTile(
          leading: GestureDetector(
            onTap: () => _goToUserProfile(userId),
            child: CircleAvatar(
              backgroundImage: profileImage.isNotEmpty
                  ? (profileImage.startsWith('assets/')
                  ? AssetImage(profileImage)
                  : NetworkImage(profileImage) as ImageProvider)
                  : null,
              child: profileImage.isEmpty ? const Icon(Icons.person) : null,
            ),
          ),
          title: GestureDetector(
            onTap: () => _goToUserProfile(userId),
            child: Text(
              displayName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          trailing: const Icon(Icons.more_vert),
        );
      },
    );
  }

  /// Build post image widget (handles both asset and URL)
  Widget _buildPostImage(String? asset, String? url) {
    if (asset != null && asset.isNotEmpty) {
      return Image.asset(
        asset,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: 300,
            color: Colors.grey[300],
            child: const Center(child: Icon(Icons.broken_image)),
          );
        },
      );
    } else if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        width: double.infinity,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            height: 300,
            color: Colors.grey[200],
            child: const Center(child: CircularProgressIndicator()),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: 300,
            color: Colors.grey[300],
            child: const Center(child: Icon(Icons.broken_image)),
          );
        },
      );
    }
    return const SizedBox();
  }

  /// Build action buttons row (Like, Comment, Share, Bookmark)
  Widget _buildActionButtons(Map<String, dynamic> postData, String postOwnerId, bool isLiked, int likeCount) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          /// Like button with scale animation when tapping
          GestureDetector(
            onTap: () => _toggleLike(postData, postOwnerId),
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
          const SizedBox(width: 16),

          /// Comment button (scrolls to comments section)
          GestureDetector(
            onTap: () {
              if (_scrollController.hasClients) {
                _scrollController.animateTo(
                  _scrollController.position.maxScrollExtent,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                );
              }
            },
            child: const Icon(Icons.chat_bubble_outline, size: 28),
          ),
          const SizedBox(width: 16),

          /// Share button
          GestureDetector(
            onTap: () => _showShareDialog(postData, postData['username'] ?? 'User'),
            child: const Icon(Icons.send, size: 28),
          ),
          const Spacer(),

          /// Bookmark button (placeholder)
          const Icon(Icons.bookmark_border, size: 28),
        ],
      ),
    );
  }

  /// Build comments list stream from Firestore
  /// Shows real-time comments with optional highlight for specific comment
  Widget _buildCommentsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .collection('comments')
          .orderBy('timestamp', descending: false) // Oldest first
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final comments = snapshot.data!.docs;

        if (comments.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              "No comments yet. Be the first to comment!",
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(), // Nested scroll inside SingleChildScrollView
          itemCount: comments.length,
          itemBuilder: (context, index) {
            final comment = comments[index].data() as Map<String, dynamic>;
            final commentId = comments[index].id;
            final bool isHighlighted = commentId == widget.highlightCommentId;

            return Container(
              color: isHighlighted ? Colors.yellow.withOpacity(0.3) : null,
              child: ListTile(
                leading: CircleAvatar(
                  child: Text(
                    (comment['username'] ?? 'U')[0].toUpperCase(),
                  ),
                ),
                title: Text(
                  comment['username'] ?? 'Unknown',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: Text(comment['text'] ?? ''),
              ),
            );
          },
        );
      },
    );
  }

  /// Build bottom comment input bar with keyboard animation fix
  /// Uses AnimatedPadding to move up when keyboard appears
  Widget _buildCommentInput() {
    return AnimatedPadding(
      /// Get keyboard height from MediaQuery and add as bottom padding
      /// This pushes the input field above the keyboard when typing
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      /// Smooth animation duration for the padding change
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Colors.grey[300]!)),
          ),
          child: StreamBuilder<DocumentSnapshot>(
            /// Get post owner ID for creating notification
            stream: FirebaseFirestore.instance
                .collection('posts')
                .doc(widget.postId)
                .snapshots(),
            builder: (context, snapshot) {
              String postOwnerId = '';
              if (snapshot.hasData && snapshot.data!.exists) {
                final data = snapshot.data!.data() as Map<String, dynamic>;
                postOwnerId = data['userId'] ?? '';
              }

              return Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: const InputDecoration(
                        hintText: "Add a comment...",
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),
                  ),
                  _isPostingComment
                      ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : IconButton(
                    onPressed: () => _addComment(postOwnerId),
                    icon: const Icon(Icons.send, color: Colors.blue),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// ShareDialog - Reusable dialog to share post with mutual followers
class ShareDialog extends StatefulWidget {
  final String postId;
  final String? postImageAsset;
  final String? postImageUrl;
  final String caption;
  final String username;

  const ShareDialog({
    super.key,
    required this.postId,
    this.postImageAsset,
    this.postImageUrl,
    required this.caption,
    required this.username,
  });

  @override
  State<ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<ShareDialog> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _mutualUsers = [];

  @override
  void initState() {
    super.initState();
    _loadMutualUsers();
  }

  /// Load users who follow each other (mutual connection)
  /// Gets intersection of following and followers lists
  Future<void> _loadMutualUsers() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    try {
      /// Get users current user is following
      final followingSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .collection('following')
          .get();

      final followingIds = followingSnapshot.docs.map((d) => d.id).toList();

      /// Get users who follow current user
      final followersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .collection('followers')
          .get();

      final followerIds = followersSnapshot.docs.map((d) => d.id).toList();

      /// Find intersection (mutual followers)
      final mutualIds = followingIds.where((id) => followerIds.contains(id)).toList();

      /// Load user details for each mutual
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

  /// Send post as message to selected user
  /// Creates chat room if doesn't exist and adds shared post message
  Future<void> _sendToUser(String otherUserId, String otherUserName) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    Navigator.pop(context); // Close dialog

    /// Generate consistent chat ID by sorting UIDs
    List<String> ids = [currentUser.uid, otherUserId];
    ids.sort();
    String chatId = ids.join("_");

    /// Prepare share data structure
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

      /// Create chat document if doesn't exist
      if (!chatDoc.exists) {
        await chatRef.set({
          'users': [currentUser.uid, otherUserId],
          'lastMessage': '',
          'lastTime': Timestamp.now(),
        });
      }

      /// Add shared post message to chat
      await chatRef.collection('messages').add({
        'senderId': currentUser.uid,
        'text': displayText,
        'shareData': shareData,
        'timestamp': Timestamp.now(),
        'isSharedPost': true,
        'originalPostId': widget.postId,
      });

      /// Update chat metadata with last message
      await chatRef.update({
        'lastMessage': displayText,
        'lastTime': Timestamp.now(),
      });

      /// Navigate to chat room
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