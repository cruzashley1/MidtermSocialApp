import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final TextEditingController _captionController = TextEditingController();

  // Changed: Store selected asset path instead of File/Uint8List
  String? _selectedImageAsset;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isPosting = false;

  // Pre-defined images in your assets folder
  final List<String> _availableImages = [
    'assets/posts/post1.jpg',
    'assets/posts/post2.png',
    'assets/posts/post3.jpg',
    'assets/posts/post4.png',
    'assets/posts/post5.jpg',
    'assets/posts/post6.png',
    'assets/posts/post7.jpg',
    'assets/posts/post8.jpg',
    'assets/posts/post9.jpg',
    'assets/posts/post10.jpg',
    'assets/posts/post11.jpg',
    'assets/posts/post12.jpg',
    'assets/posts/post13.jpg',
    'assets/posts/post14.jpg',
    'assets/posts/post15.png',
    'assets/posts/post16.png',
    'assets/posts/post17.jpg',
    'assets/posts/post18.jpg',
    'assets/posts/post19.jpg',
    'assets/posts/post20.jpg',
  ];

  // Show image picker bottom sheet
  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          height: 400,
          child: Column(
            children: [
              const Text(
                "Select an image",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: _availableImages.length,
                  itemBuilder: (context, index) {
                    final imagePath = _availableImages[index];
                    final isSelected = _selectedImageAsset == imagePath;

                    return GestureDetector(
                      onTap: () {
                        setState(() => _selectedImageAsset = imagePath);
                        Navigator.pop(context);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected ? Colors.blue : Colors.transparent,
                            width: 3,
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

  Future<void> _postContent() async {
    final user = _auth.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("You must be logged in to post")));
      return;
    }

    final caption = _captionController.text.trim();
    if (caption.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Caption cannot be empty")));
      return;
    }

    // Changed: Check for asset instead of file/webImage
    if (_selectedImageAsset == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please select an image")));
      return;
    }

    setState(() => _isPosting = true);

    try {
      // Changed: No upload needed, just store the asset path directly
      await _firestore.collection('posts').add({
        'userId': user.uid,
        'username': user.displayName ?? 'Anonymous',
        'profilePic': user.photoURL ?? '',
        'caption': caption,
        'imageAsset': _selectedImageAsset, // Store asset path instead of URL
        'timestamp': FieldValue.serverTimestamp(),
        'likes': [],
        'commentCount': 0,
      });

      _captionController.clear();
      _selectedImageAsset = null;

      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Post Created!")));

      // Optional: Go back after posting
      // Navigator.pop(context);

    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _isPosting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Changed: Build preview based on selected asset
    Widget imagePreview;
    if (_selectedImageAsset != null) {
      imagePreview = Image.asset(_selectedImageAsset!, fit: BoxFit.cover);
    } else {
      imagePreview = const Center(
          child: Icon(Icons.add_a_photo, size: 50, color: Colors.black54));
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black87),
        title: const Text("Create Post",
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Changed: Tap opens bottom sheet with grid instead of file picker
            GestureDetector(
              onTap: _showImagePicker,
              child: Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(12)),
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(12), child: imagePreview),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _captionController,
              maxLines: 3,
              decoration: InputDecoration(
                  hintText: "Write a caption...",
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12))),
            ),
            const SizedBox(height: 20),
            _isPosting
                ? const Column(
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 8),
                Text("Posting...")
              ],
            )
                : SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _postContent,
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                child: const Text("Post",
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }
}