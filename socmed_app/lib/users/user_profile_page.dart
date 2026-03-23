import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/users/following_page.dart';
import '/users/followers_page.dart';
import '/users/chat_room_page.dart';

class UserProfilePage extends StatefulWidget {
  const UserProfilePage({
    super.key,
    required this.userId,
  });

  final String userId;

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  bool isFollowing = false;
  bool isLoading = false;

  Future<void> followUser() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final currentUserId = currentUser.uid;
    final targetUserId = widget.userId;

    if (currentUserId == targetUserId) return;

    setState(() => isLoading = true);

    final followerRef = FirebaseFirestore.instance
        .collection('users')
        .doc(targetUserId)
        .collection('followers')
        .doc(currentUserId);

    final followingRef = FirebaseFirestore.instance
        .collection('users')
        .doc(currentUserId)
        .collection('following')
        .doc(targetUserId);

    final doc = await followerRef.get();

    if (doc.exists) {
      await followerRef.delete();
      await followingRef.delete();
    } else {
      await followerRef.set({'followedAt': Timestamp.now()});
      await followingRef.set({'followedAt': Timestamp.now()});

      await FirebaseFirestore.instance.collection('notifications').add({
        'type': 'follow',
        'senderId': currentUserId,
        'senderName': currentUser.displayName ?? 'Someone',
        'receiverId': targetUserId,
        'message': '${currentUser.displayName ?? 'Someone'} started following you',
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });
    }

    setState(() {
      isFollowing = !doc.exists;
      isLoading = false;
    });
  }

  @override
  void initState() {
    super.initState();
    checkIfFollowing();
  }

  Future<void> checkIfFollowing() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.userId)
        .collection('followers')
        .doc(currentUser.uid)
        .get();

    if (doc.exists) {
      setState(() => isFollowing = true);
    }
  }

  Widget _buildPostImage(String? imageAsset, String? imageUrl) {
    if (imageAsset != null && imageAsset.isNotEmpty) {
      return Image.asset(
        imageAsset,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) =>
        const Center(child: Icon(Icons.broken_image)),
      );
    } else if (imageUrl != null && imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            color: Colors.grey[200],
            child: const Center(child: CircularProgressIndicator()),
          );
        },
        errorBuilder: (context, error, stackTrace) =>
        const Center(child: Icon(Icons.broken_image)),
      );
    } else {
      return const Center(child: Icon(Icons.image, color: Colors.grey));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Changed: White background instead of grey

      // ============================================
      // APP BAR - Shows @username instead of "User Profile"
      // ============================================
      appBar: AppBar(
        // REMOVED: title: const Text("User Profile")
        // NEW: Dynamic title with username
        title: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(widget.userId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return const Text("Profile"); // Fallback while loading
            }
            final data = snapshot.data!.data() as Map<String, dynamic>;
            final name = data['name'] ?? "user";
            return Text(
              "@$name", // Added @ symbol before username
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            );
          },
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0, // Removed shadow for cleaner look
        iconTheme: const IconThemeData(color: Colors.black87),
      ),

      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("User not found"));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;

          String name = data['name'] ?? "No Name";
          String bio = data['bio'] ?? "";
          String? profileImage = data['profileImage'];
          String? coverImage = data['coverImage'];

          return SingleChildScrollView(
            child: Column(
              children: [
                // ============================================
                // REMOVED: Header section with username and grey background
                // The @username is now in the app bar instead
                // ============================================

                // ============================================
                // COVER PHOTO + PROFILE IMAGE (directly at top now)
                // ============================================
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    /// COVER IMAGE
                    Container(
                      height: 200,
                      width: double.infinity,
                      color: Colors.grey[300],
                      child: coverImage != null && coverImage.isNotEmpty
                          ? _buildCoverImage(coverImage)
                          : const Center(
                        child: Icon(Icons.image, size: 50, color: Colors.grey),
                      ),
                    ),

                    /// PROFILE IMAGE
                    Positioned(
                      bottom: -50,
                      child: CircleAvatar(
                        radius: 55,
                        backgroundColor: Colors.white,
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.grey[300],
                          backgroundImage: profileImage != null && profileImage.isNotEmpty
                              ? _getProfileImageProvider(profileImage)
                              : null,
                          child: profileImage == null || profileImage.isEmpty
                              ? const Icon(Icons.person, size: 50, color: Colors.grey)
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 60),

                /// NAME (without @ symbol here since it's in app bar)
                Text(
                  "@$name",
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                /// BIO
                Text(
                  bio,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 20),

                /// FOLLOW & MESSAGE BUTTONS
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: isLoading ? null : followUser,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isFollowing ? Colors.blueGrey : Colors.blue,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 10,
                        ),
                      ),
                      child: Text(
                        isLoading
                            ? "Loading..."
                            : isFollowing
                            ? "Following"
                            : "Follow",
                      ),
                    ),

                    const SizedBox(width: 15),

                    OutlinedButton(
                      onPressed: () async {
                        final currentUser = FirebaseAuth.instance.currentUser;
                        if (currentUser == null) return;

                        final currentUserId = currentUser.uid;
                        final otherUserId = widget.userId;

                        if (currentUserId == otherUserId) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("You can't message yourself")),
                          );
                          return;
                        }

                        List<String> ids = [currentUserId, otherUserId];
                        ids.sort();
                        String chatId = ids.join("_");

                        final userDoc = await FirebaseFirestore.instance
                            .collection('users')
                            .doc(otherUserId)
                            .get();

                        final userData = userDoc.data() as Map<String, dynamic>;

                        final chatRef = FirebaseFirestore.instance
                            .collection('chats')
                            .doc(chatId);

                        final chatDoc = await chatRef.get();

                        if (!chatDoc.exists) {
                          await chatRef.set({
                            'users': [currentUserId, otherUserId],
                            'lastMessage': '',
                            'lastMessageTime': Timestamp.now(),
                          });
                        }

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ChatRoomPage(
                              chatId: chatId,
                              otherUserId: otherUserId,
                              otherUserName: userData['name'] ?? "User",
                              otherUserImage: userData['profileImage'] ?? "",
                            ),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 10,
                        ),
                      ),
                      child: const Text("Message"),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                /// STATS ROW
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('posts')
                            .where('userId', isEqualTo: widget.userId)
                            .snapshots(),
                        builder: (context, postsSnapshot) {
                          int postsCount = postsSnapshot.hasData
                              ? postsSnapshot.data!.docs.length
                              : 0;
                          return ProfileStat(
                            title: "Posts",
                            value: postsCount.toString(),
                          );
                        },
                      ),

                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => FollowersPage(userId: widget.userId),
                            ),
                          );
                        },
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(widget.userId)
                              .collection('followers')
                              .snapshots(),
                          builder: (context, snapshot) {
                            int count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                            return ProfileStat(
                              title: "Followers",
                              value: count.toString(),
                            );
                          },
                        ),
                      ),

                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => FollowingPage(userId: widget.userId),
                            ),
                          );
                        },
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(widget.userId)
                              .collection('following')
                              .snapshots(),
                          builder: (context, snapshot) {
                            int count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                            return ProfileStat(
                              title: "Following",
                              value: count.toString(),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                /// POSTS GRID
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('posts')
                      .where('userId', isEqualTo: widget.userId)
                      .orderBy('timestamp', descending: true)
                      .snapshots(),
                  builder: (context, postsSnapshot) {
                    if (postsSnapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!postsSnapshot.hasData || postsSnapshot.data!.docs.isEmpty) {
                      return Container(
                        height: 200,
                        alignment: Alignment.center,
                        child: const Text(
                          "No posts yet",
                          style: TextStyle(color: Colors.grey),
                        ),
                      );
                    }

                    final posts = postsSnapshot.data!.docs;

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 5,
                          crossAxisSpacing: 5,
                        ),
                        itemCount: posts.length,
                        itemBuilder: (context, index) {
                          final post = posts[index].data() as Map<String, dynamic>;
                          final imageAsset = post['imageAsset'] as String?;
                          final imageUrl = post['imageUrl'] as String?;

                          return GestureDetector(
                            onTap: () {
                              _showPostDetail(context, post);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.grey[300],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: _buildPostImage(imageAsset, imageUrl),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),

                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCoverImage(String coverImage) {
    if (coverImage.startsWith('assets/')) {
      return Image.asset(
        coverImage,
        fit: BoxFit.cover,
        width: double.infinity,
        height: 200,
        errorBuilder: (context, error, stackTrace) => Container(
          color: Colors.grey[300],
          child: const Center(child: Icon(Icons.broken_image)),
        ),
      );
    } else {
      return Image.network(
        coverImage,
        fit: BoxFit.cover,
        width: double.infinity,
        height: 200,
        errorBuilder: (context, error, stackTrace) => Container(
          color: Colors.grey[300],
          child: const Center(child: Icon(Icons.broken_image)),
        ),
      );
    }
  }

  ImageProvider? _getProfileImageProvider(String profileImage) {
    if (profileImage.startsWith('assets/')) {
      return AssetImage(profileImage);
    } else {
      return NetworkImage(profileImage);
    }
  }

  void _showPostDetail(BuildContext context, Map<String, dynamic> post) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Post"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(post['caption'] ?? "No caption"),
            const SizedBox(height: 10),
            Text(
              "Posted by: ${post['username'] ?? 'Unknown'}",
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }
}

class ProfileStat extends StatelessWidget {
  final String title;
  final String value;

  const ProfileStat({
    super.key,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          title,
          style: const TextStyle(color: Colors.grey),
        ),
      ],
    );
  }
}