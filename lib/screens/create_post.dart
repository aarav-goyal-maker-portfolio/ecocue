import 'package:ecohealth/widgets/create_post_page_widgets.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/services/post_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  bool _isPosting = false;
  bool isLoading = true;
  Map<String, dynamic>? userProfile;
  List<String> availablePosts = [];
  String? selectedPost;
  bool isLoadingPosts = true;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    _loadAvailablePosts();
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

  Future<void> _loadAvailablePosts() async {
    try {
      setState(() {
        isLoadingPosts = true;
      });

      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No access token available');
      }

      final response = await http.get(
        Uri.parse('https://bckn.bytespheredigital.com/api/feed/allposts'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      ).timeout(Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final comments = data['data']['comments'] as Map<String, dynamic>;
        
        // Extract all comment values except metadata
        final posts = <String>[];
        comments.forEach((key, value) {
          if (key.startsWith('p') && value is String) {
            posts.add(value);
          }
        });

        setState(() {
          availablePosts = posts;
          isLoadingPosts = false;
        });
      } else {
        throw Exception('Failed to load posts: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading available posts: $e');
      setState(() {
        isLoadingPosts = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load post options: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Media upload methods removed

  Future<void> _createPost() async {
    if (selectedPost == null || selectedPost!.trim().isEmpty) {
      _showSnackBar('Please select a post to share', isError: true);
      return;
    }

    // Show confirmation dialog
    final confirmed = await _showConfirmationDialog();
    if (!confirmed) return;

    setState(() {
      _isPosting = true;
    });

    try {
      final result = await PostService.createPost(
        textContent: selectedPost!.trim(),
        media: null, // No media uploads allowed
      );

      if (result['success']) {
        _showSnackBar('Post shared successfully!');
        setState(() {
          selectedPost = null;
        });
        if (!mounted) return;
        context.pop();
      } else {
        print('Error details: ${result['details']}');
        _showSnackBar(
          result['error'] ?? 'Failed to share post',
          isError: true,
        );
      }
    } catch (e) {
      print('Exception in _createPost: $e');
      _showSnackBar('An error occurred while sharing the post', isError: true);
    } finally {
      setState(() {
        _isPosting = false;
      });
    }
  }

  Future<bool> _showConfirmationDialog() async {
    return await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Confirm Post',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontWeight: FontWeight.w600,
              color: context.signUpTextHeader,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to post this?',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: context.signUpTextHeader,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Text(
                  selectedPost ?? '',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    color: AppColors.lightSignUpHeader,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: Colors.grey[600],
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.signUpWithEmailButtonColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text(
                'Post',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    ) ?? false;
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
                          'Share an eco-friendly message',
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

            // Post Selection Section
            Expanded(
              child: isLoadingPosts
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : availablePosts.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No posts available at the moment',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _loadAvailablePosts,
                                child: const Text(
                                  'Retry',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                'Choose a post to share:',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: context.signUpTextHeader,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Expanded(
                              child: ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: availablePosts.length,
                                itemBuilder: (context, index) {
                                  final post = availablePosts[index];
                                  final isSelected = selectedPost == post;
                                  
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    decoration: BoxDecoration(
                                      color: isSelected 
                                          ? AppColors.signUpWithEmailButtonColor.withOpacity(0.1)
                                          : Colors.white,
                                      border: Border.all(
                                        color: isSelected 
                                            ? AppColors.signUpWithEmailButtonColor
                                            : Colors.grey[300]!,
                                        width: isSelected ? 2 : 1,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap: () {
                                          setState(() {
                                            selectedPost = isSelected ? null : post;
                                          });
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 20,
                                                height: 20,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: isSelected 
                                                        ? AppColors.signUpWithEmailButtonColor
                                                        : Colors.grey[400]!,
                                                    width: 2,
                                                  ),
                                                  color: isSelected 
                                                      ? AppColors.signUpWithEmailButtonColor
                                                      : Colors.transparent,
                                                ),
                                                child: isSelected
                                                    ? const Icon(
                                                        Icons.check,
                                                        color: Colors.white,
                                                        size: 14,
                                                      )
                                                    : null,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Text(
                                                  post,
                                                  style: TextStyle(
                                                    fontFamily: 'Lexend',
                                                    fontSize: 14,
                                                    color: AppColors.lightSignUpHeader,
                                                    height: 1.4,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
            ),

            // Post Button
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: (_isPosting || selectedPost == null) ? null : _createPost,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      (_isPosting || selectedPost == null)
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
                        : Text(
                          selectedPost == null ? 'Select a post first' : 'Share Post',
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
    super.dispose();
  }
}