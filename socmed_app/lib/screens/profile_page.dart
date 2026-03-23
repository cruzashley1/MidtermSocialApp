import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '/screens/login_page.dart';
import '/screens/post_detail_page.dart';
import '/menu/edit_profile.dart';
import '/menu/archive.dart';
import '/menu/saved_posts.dart';
import '/menu/settings.dart';
import '/menu/about.dart';
import '/menu/help_support.dart';
import '/users/followers_page.dart';
import '/users/following_page.dart';

/// ProfilePage - Displays current user's profile with posts, stats, and menu
/// Includes profile/cover photo selection, follower/following counts, and posts grid
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  /// Get currently logged in Firebase user
  final user = FirebaseAuth.instance.currentUser;

  /// Pre-defined profile images for avatar selection
  final List<String> _profileImages = [
    'assets/images/profiles/profile1.jpg',
    'assets/images/profiles/profile2.jpg',
    'assets/images/profiles/profile3.jpg',
    'assets/images/profiles/profile4.jpg',
    'assets/images/profiles/profile5.jpg',
    'assets/images/profiles/profile6.jpg',
    'assets/images/profiles/profile7.jpg',
    'assets/images/profiles/profile8.jpg',
    'assets/images/profiles/profile9.jpg',
    'assets/images/profiles/profile10.png',
    'assets/images/profiles/profile11.jpg',
    'assets/images/profiles/profile12.jpg',
    'assets/images/profiles/profile13.jpg',
    'assets/images/profiles/profile14.jpg',
    'assets/images/profiles/profile15.jpg',
    'assets/images/profiles/profile16.jpg',
    'assets/images/profiles/profile17.jpg',
    'assets/images/profiles/profile18.jpg',
    'assets/images/profiles/profile19.jpg',
    'assets/images/profiles/profile20.jpg',
  ];

  /// Pre-defined cover images for banner selection
  final List<String> _coverImages = [
    'assets/images/covers/cover1.jpg',
    'assets/images/covers/cover2.jpg',
    'assets/images/covers/cover3.jpg',
    'assets/images/covers/cover4.jpg',
    'assets/images/covers/cover5.jpg',
    'assets/images/covers/cover6.jpg',
    'assets/images/covers/cover7.jpg',
    'assets/images/covers/cover8.jpg',
    'assets/images/covers/cover9.jpg',
    'assets/images/covers/cover10.jpg',
    'assets/images/covers/cover11.jpg',
    'assets/images/covers/cover12.jpg',
    'assets/images/covers/cover13.jpg',
    'assets/images/covers/cover14.jpg',
    'assets/images/covers/cover15.jpg',
    'assets/images/covers/cover16.jpg',
    'assets/images/covers/cover17.jpg',
    'assets/images/covers/cover18.jpg',
    'assets/images/covers/cover19.jpg',
    'assets/images/covers/cover20.jpg',
  ];

  /// Show bottom sheet for selecting profile or cover image
  /// [isProfile] true for avatar, false for cover photo
  void _showImagePicker(bool isProfile) {
    final images = isProfile ? _profileImages : _coverImages;
    final title = isProfile ? "Select Profile Photo" : "Select Cover Photo";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          height: 400,
          child: Column(
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: images.length,
                  itemBuilder: (context, index) {
                    final imagePath = images[index];

                    return GestureDetector(
                      onTap: () => _updateImage(imagePath, isProfile),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.blue,
                            width: 2,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.asset(
                            imagePath,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Update selected image in Firestore database
  /// [imagePath] path to selected asset image
  /// [isProfile] true to update avatar, false for cover
  Future<void> _updateImage(String imagePath, bool isProfile) async {
    if (user == null) return;

    Navigator.pop(context);

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user?.uid)
          .update({
        isProfile ? "profileImage" : "coverImage": imagePath,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isProfile
                ? "Profile photo updated successfully"
                : "Cover photo updated successfully",
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print("Update error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error updating image: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      endDrawer: const MainMenuDrawer(),
      body: SafeArea(
        child: currentUser == null
            ? const Center(child: Text("No user logged in"))
            : StreamBuilder<DocumentSnapshot>(
          /// Real-time stream of user profile data
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .snapshots(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
              return const Center(child: Text("User profile not found"));
            }

            var userData = userSnapshot.data!.data() as Map<String, dynamic>;

            String name = userData['name'] ?? "No Name";
            String bio = userData['bio'] ?? "";
            String? profileImage = userData['profileImage'];
            String? coverImage = userData['coverImage'];

            return SingleChildScrollView(
              child: Column(
                children: [
                  /// HEADER with username and menu button
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '@$name',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Builder(
                          builder: (context) => GestureDetector(
                            onTap: () {
                              Scaffold.of(context).openEndDrawer();
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(Icons.menu, size: 28),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  /// COVER PHOTO + PROFILE AVATAR STACK
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      /// Cover photo with tap to change
                      GestureDetector(
                        onTap: () => _showImagePicker(false),
                        child: coverImage != null && coverImage.isNotEmpty
                            ? Image.asset(
                          coverImage,
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        )
                            : Container(
                          height: 200,
                          width: double.infinity,
                          color: Colors.grey[300],
                          child: const Center(
                            child: Icon(Icons.image, size: 50, color: Colors.grey),
                          ),
                        ),
                      ),
                      /// Camera icon for cover
                      Positioned(
                        top: 15,
                        right: 15,
                        child: GestureDetector(
                          onTap: () => _showImagePicker(false),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.black.withOpacity(0.6),
                            child: const Icon(
                              Icons.camera_alt,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      /// Profile avatar positioned at bottom of cover
                      Positioned(
                        bottom: -50,
                        child: GestureDetector(
                          onTap: () => _showImagePicker(true),
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 55,
                                backgroundColor: Colors.white,
                                child: CircleAvatar(
                                  radius: 50,
                                  backgroundColor: Colors.grey[300],
                                  backgroundImage: profileImage != null && profileImage.isNotEmpty
                                      ? AssetImage(profileImage)
                                      : null,
                                  child: profileImage == null || profileImage.isEmpty
                                      ? const Icon(Icons.person, size: 50, color: Colors.grey)
                                      : null,
                                ),
                              ),
                              /// Camera icon for profile
                              Positioned(
                                bottom: 5,
                                right: 5,
                                child: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: Colors.black.withOpacity(0.7),
                                  child: const Icon(
                                    Icons.camera_alt,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 60),

                  /// USER NAME DISPLAY
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  /// USER BIO DISPLAY
                  Text(
                    bio,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// STATS ROW - Posts, Followers, Following
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        /// Posts count from Firestore query
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('posts')
                              .where('userId', isEqualTo: currentUser.uid)
                              .snapshots(),
                          builder: (context, postsSnapshot) {
                            int postsCount = 0;
                            if (postsSnapshot.hasData) {
                              postsCount = postsSnapshot.data!.docs.length;
                            }
                            return ProfileStat(
                              title: "Posts",
                              value: postsCount.toString(),
                            );
                          },
                        ),
                        /// Followers count with navigation
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(currentUser.uid)
                              .collection('followers')
                              .snapshots(),
                          builder: (context, snapshot) {
                            int followersCount = 0;
                            if (snapshot.hasData) {
                              followersCount = snapshot.data!.docs.length;
                            }
                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => FollowersPage(userId: currentUser.uid),
                                  ),
                                );
                              },
                              child: ProfileStat(
                                title: "Followers",
                                value: followersCount.toString(),
                              ),
                            );
                          },
                        ),
                        /// Following count with navigation
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(currentUser.uid)
                              .collection('following')
                              .snapshots(),
                          builder: (context, snapshot) {
                            int followingCount = 0;
                            if (snapshot.hasData) {
                              followingCount = snapshot.data!.docs.length;
                            }
                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => FollowingPage(userId: currentUser.uid),
                                  ),
                                );
                              },
                              child: ProfileStat(
                                title: "Following",
                                value: followingCount.toString(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  /// USER POSTS GRID
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('posts')
                        .where('userId', isEqualTo: currentUser.uid)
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
                            /// Get the post document ID for navigation
                            final postId = posts[index].id;

                            return GestureDetector(
                              /// Navigate to PostDetailPage when post is tapped
                              onTap: () => _navigateToPostDetail(postId),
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
      ),
    );
  }

  /// Build post image widget handling both asset and network images
  Widget _buildPostImage(String? imageAsset, String? imageUrl) {
    if (imageAsset != null && imageAsset.isNotEmpty) {
      return Image.asset(
        imageAsset,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return const Center(child: Icon(Icons.broken_image));
        },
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
        errorBuilder: (context, error, stackTrace) {
          return const Center(child: Icon(Icons.broken_image));
        },
      );
    } else {
      return const Center(child: Icon(Icons.image, color: Colors.grey));
    }
  }

  /// Navigate to PostDetailPage when a post is tapped
  /// [postId] is the Firestore document ID of the post
  void _navigateToPostDetail(String postId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PostDetailPage(
          postId: postId,
        ),
      ),
    );
  }
}

/// Reusable widget for displaying profile statistics (count + label)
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

/// Reusable widget for displaying grid post images
class PostImage extends StatelessWidget {
  final String imagePath;

  const PostImage(this.imagePath, {super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.asset(
        imagePath,
        fit: BoxFit.cover,
      ),
    );
  }
}

/// MainMenuDrawer - Side drawer with navigation menu and logout
/// Contains links to profile settings, saved posts, and logout
class MainMenuDrawer extends StatelessWidget {
  const MainMenuDrawer({super.key});

  /// Sign out user from Firebase Auth and navigate to login
  /// Clears entire navigation stack so user cannot go back
  Future<void> _logout(BuildContext context) async {
    try {
      /// Sign out from Firebase Authentication
      /// This clears the auth state and triggers AuthGate to show login page
      await FirebaseAuth.instance.signOut();

      /// Close the drawer before navigating
      Navigator.pop(context);

      /// Navigate to login page and remove all previous routes from stack
      /// (route) => false means remove all routes, preventing back navigation
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
            (route) => false,
      );
    } catch (e) {
      /// Show error if logout fails
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Logout failed: $e")),
      );
    }
  }

  /// Show confirmation dialog before logging out
  /// Prevents accidental logout
  void _showLogoutConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Confirm Logout"),
          content: const Text("Are you sure you want to log out?"),
          actions: [
            /// Cancel button - close dialog only
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text("Cancel"),
            ),
            /// Logout button - confirm and sign out
            TextButton(
              onPressed: () async {
                Navigator.pop(context); // Close dialog
                await _logout(context); // Perform logout
              },
              child: const Text(
                "Logout",
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Text(
              "Menu",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            const Divider(),
            /// Edit Profile menu item
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text("Edit Profile"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const EditProfilePage(),
                  ),
                );
              },
            ),
            /// Archive menu item
            ListTile(
              leading: const Icon(Icons.archive_outlined),
              title: const Text("Archive"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ArchivePage(),
                  ),
                );
              },
            ),
            /// Saved Posts menu item
            ListTile(
              leading: const Icon(Icons.bookmark_border),
              title: const Text("Saved Posts"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SavedPostsPage(),
                  ),
                );
              },
            ),
            /// Settings menu item
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text("Settings"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SettingsPage(),
                  ),
                );
              },
            ),
            /// About menu item
            ListTile(
              leading: const Icon(Icons.help),
              title: const Text("About"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AboutPage(),
                  ),
                );
              },
            ),
            /// Help & Support menu item
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text("Help & Support"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const HelpSupportPage(),
                  ),
                );
              },
            ),
            const Spacer(),
            const Divider(),
            /// Logout menu item with confirmation dialog
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                "Logout",
                style: TextStyle(color: Colors.red),
              ),
              onTap: () => _showLogoutConfirmDialog(context),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}