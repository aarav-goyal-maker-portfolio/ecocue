import 'package:ecohealth/widgets/create_post_page_widgets.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/services/post_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/services/api_service.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _postController = TextEditingController();
  bool _isPosting = false;
  bool isLoading = true;
  Map<String, dynamic>? userProfile;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    try {
      // Set loading state
      setState(() {
        isLoading = true;
      });

      // First try to get cached user data
      final cachedUserData = await TokenManager.getUserData();
      if (cachedUserData != null) {
        setState(() {
          userProfile = cachedUserData;
          isLoading = false;
        });
      }

      // Then fetch fresh data from API
      final freshProfile = await ApiService.getUserProfile();
      if (freshProfile != null) {
        setState(() {
          userProfile = freshProfile;
          isLoading = false;
        });

        // Update cached data
        await TokenManager.saveTokens(
          accessToken: await TokenManager.getAccessToken() ?? '',
          refreshToken: await TokenManager.getRefreshToken() ?? '',
          userData: freshProfile,
        );
      } else {
        // If API call fails but we have cached data, that's ok
        if (cachedUserData == null) {
          setState(() {
            isLoading = false;
          });

          // Check mounted before using context
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to load profile data'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      print('Error loading profile: $e');
      setState(() {
        isLoading = false;
      });

      // Check mounted before using context
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading profile: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Media upload methods removed

  Future<void> _createPost() async {
    if (_postController.text.trim().isEmpty) {
      _showSnackBar('Please enter some content for your post', isError: true);
      return;
    }

    setState(() {
      _isPosting = true;
    });

    try {
      final result = await PostService.createPost(
        textContent: _postController.text.trim(),
        media: null, // No media uploads allowed
      );

      if (result['success']) {
        _showSnackBar('Post created successfully!');
        _postController.clear();
        if (!mounted) return;
        context.pop();
      } else {
        print('Error details: ${result['details']}');
        _showSnackBar(
          result['error'] ?? 'Failed to create post',
          isError: true,
        );
      }
    } catch (e) {
      print('Exception in _createPost: $e');
      _showSnackBar('An error occurred while creating the post', isError: true);
    } finally {
      setState(() {
        _isPosting = false;
      });
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _buildProfilePicture() {
    String? profilePictureUrl = userProfile?['profilePictureUrl'];
    final displayName =
        userProfile?['displayName'] ??
        userProfile?['name'] ??
        userProfile?['email']?.split('@')[0] ??
        'User';

    if (isLoading) {
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.grey[300],
        ),
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: context.signUpTextHeader, width: 1),
      ),
      child:
          profilePictureUrl != null && profilePictureUrl.isNotEmpty
              ? ClipOval(
                child: Image.network(
                  profilePictureUrl,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return _buildDefaultAvatar(displayName);
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.grey[200],
                      ),
                      child: const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  },
                ),
              )
              : _buildDefaultAvatar(displayName),
    );
  }

  Widget _buildDefaultAvatar(String displayName) {
    final firstLetter =
        displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            _getAvatarColor(displayName),
            _getAvatarColor(displayName).withAlpha(200),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          firstLetter,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            fontFamily: 'Lexend',
          ),
        ),
      ),
    );
  }

  Color _getAvatarColor(String name) {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal,
      Colors.indigo,
      Colors.pink,
    ];

    final index = name.hashCode % colors.length;
    return colors[index.abs()];
  }

  @override
  Widget build(BuildContext context) {
    final displayName =
        userProfile?['displayName'] ??
        userProfile?['name'] ??
        userProfile?['email']?.split('@')[0] ??
        'User';

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Header(),

            const SizedBox(height: 20),

            // User Info Section
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  // Profile Picture
                  _buildProfilePicture(),
                  const SizedBox(width: 12),
                  // User Name
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        isLoading
                            ? Container(
                              width: 100,
                              height: 16,
                              decoration: BoxDecoration(
                                color: Colors.grey[300],
                                borderRadius: BorderRadius.circular(4),
                              ),
                            )
                            : Text(
                              displayName,
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: context.signUpTextHeader,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                        const SizedBox(height: 2),
                        Text(
                          'What\'s on your mind?',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 14,
                            color: context.signUpTextHeader.withAlpha(153),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Text Input Field
            TextPostContentBox(postController: _postController),

            // Media preview section removed

            // Add to your post section
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Media upload section removed
                  ],
                ),
              ),
            ),

            // Post Button
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: _isPosting ? null : _createPost,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _isPosting
                          ? Colors.grey
                          : AppColors.signUpWithEmailButtonColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  elevation: 0,
                ),
                child:
                    _isPosting
                        ? CustomPostButton()
                        : const Text(
                          'Post',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _postController.dispose();
    super.dispose();
  }
}