// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';

// Post model to handle API response
class Post {
  final String postId;
  final String userId;
  final String userName;
  final String textContent;
  final DateTime createdAt;
  final int likesCount;
  final int commentsCount;
  final List<String> likedBy;
  final String? imageUrl;
  final String? profilePictureUrl;
  final String? videoUrl;
  final String? mediaType;
  final bool isLikedByUser;
  final List<Comment> recentComments;
  final bool hasMoreComments;

  Post({
    required this.userName,
    required this.postId,
    required this.userId,
    required this.textContent,
    required this.createdAt,
    required this.likesCount,
    required this.commentsCount,
    required this.likedBy,
    this.imageUrl,
    this.profilePictureUrl,
    this.videoUrl,
    this.mediaType,
    required this.isLikedByUser,
    required this.recentComments,
    required this.hasMoreComments,
  });

  // Helper getter to check if post has any media
  bool get hasMedia => imageUrl != null || videoUrl != null;

  // Helper getter to check if post has video
  bool get hasVideo => videoUrl != null && mediaType == 'video';

  // Helper getter to check if post has image
  bool get hasImage => imageUrl != null && mediaType != 'video';

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      postId: json['postId'],
      userId: json['userId'],
      userName: json['userName'],
      textContent: json['textContent'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        json['createdAt']['_seconds'] * 1000 +
            (json['createdAt']['_nanoseconds'] / 1000000).round(),
      ),
      likesCount: json['likesCount'] ?? 0,
      commentsCount: json['commentsCount'] ?? 0,
      likedBy: List<String>.from(json['likedBy'] ?? []),
      imageUrl: json['imageUrl'],
      profilePictureUrl: json['userProfilePicture'],
      videoUrl: json['videoUrl'],
      mediaType: json['mediaType'],
      isLikedByUser: json['isLikedByUser'] ?? false,
      recentComments:
          (json['recentComments'] as List?)
              ?.map((comment) => Comment.fromJson(comment))
              .toList() ??
          [],
      hasMoreComments: json['hasMoreComments'] ?? false,
    );
  }
}

class Comment {
  final String commentId;
  final String userId;
  final String textContent;
  final DateTime createdAt;

  Comment({
    required this.commentId,
    required this.userId,
    required this.textContent,
    required this.createdAt,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      commentId: json['commentId'],
      userId: json['userId'],
      textContent: json['textContent'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        json['createdAt']['_seconds'] * 1000 +
            (json['createdAt']['_nanoseconds'] / 1000000).round(),
      ),
    );
  }
}

// API Response model
class FeedResponse {
  final List<Post> posts;
  final bool hasMore;
  final String? lastPostId;

  FeedResponse({required this.posts, required this.hasMore, this.lastPostId});

  factory FeedResponse.fromJson(Map<String, dynamic> json) {
    return FeedResponse(
      posts:
          (json['posts'] as List).map((post) => Post.fromJson(post)).toList(),
      hasMore: json['hasMore'] ?? false,
      lastPostId: json['lastPostId'],
    );
  }
}

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  List<Post> posts = [];
  bool isLoading = false;
  bool hasMore = true;
  String? lastPostId;
  Map<String, dynamic>? userProfile;
  String currentUserId = '';
  int limit = 10;
  Map<String, VideoPlayerController> _videoControllers = {};
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadPosts();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    // Dispose all video controllers
    for (var controller in _videoControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!isLoading && hasMore) {
        _loadMorePosts();
      }
    }
  }

  Future<void> _loadPosts() async {
    if (isLoading) return;

    final freshProfile = await ApiService.getUserProfile();
    if (freshProfile != null) {
      setState(() {
        userProfile = freshProfile;
        currentUserId = userProfile?['uid'] ?? userProfile?['userId'] ?? 'currentUserId';
        isLoading = false;
      });
    }
    setState(() {
      isLoading = true;
    });

    try {
      final response = await _fetchPosts();
      setState(() {
        posts = response.posts;
        hasMore = response.hasMore;
        lastPostId = response.lastPostId;
        isLoading = false;
      });
    } catch (e) {
      _showError('Failed to load posts: $e');
    }
  }

  Future<void> _loadMorePosts() async {
    if (isLoading || !hasMore) return;

    setState(() {
      isLoading = true;
    });

    try {
      final response = await _fetchPosts(lastPostId: lastPostId);
      setState(() {
        posts.addAll(response.posts);
        hasMore = response.hasMore;
        lastPostId = response.lastPostId;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      _showError('Failed to load more posts: $e');
    }
  }

  Future<FeedResponse> _fetchPosts({String? lastPostId}) async {
    final accessToken = await TokenManager.getValidAccessToken();

    if (accessToken == null) {
      throw Exception('No valid access token available');
    }

    String url =
        'https://bckn.bytespheredigital.com/api/feed/posts?limit=$limit';
    if (lastPostId != null) {
      url += '&lastPostId=$lastPostId';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final jsonData = json.decode(response.body);
      return FeedResponse.fromJson(jsonData);
    } else {
      throw Exception('Failed to load posts: ${response.statusCode}');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return 'now';
    }
  }

  Future<void> _toggleLike(Post post) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();

      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      String url =
          'https://bckn.bytespheredigital.com/api/feed/${post.postId}/like';

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final postIndex = posts.indexWhere((p) => p.postId == post.postId);
        if (postIndex != -1) {
          setState(() {
            final currentPost = posts[postIndex];

            final updatedPost = Post(
              postId: currentPost.postId,
              userId: currentPost.userId,
              userName: currentPost.userName,
              textContent: currentPost.textContent,
              createdAt: currentPost.createdAt,
              likesCount:
                  currentPost.isLikedByUser
                      ? currentPost.likesCount - 1
                      : currentPost.likesCount + 1,
              commentsCount: currentPost.commentsCount,
              likedBy:
                  currentPost.isLikedByUser
                      ? currentPost.likedBy
                          .where((id) => id != 'currentUserId')
                          .toList()
                      : [...currentPost.likedBy, 'currentUserId'],
              imageUrl: currentPost.imageUrl,
              profilePictureUrl: currentPost.profilePictureUrl,
              videoUrl: currentPost.videoUrl,
              mediaType: currentPost.mediaType,
              isLikedByUser: !currentPost.isLikedByUser,
              recentComments: currentPost.recentComments,
              hasMoreComments: currentPost.hasMoreComments,
            );

            posts[postIndex] = updatedPost;
          });
        }

        print('Like status toggled successfully');
      } else if (response.statusCode == 404) {
        print('Post not found');
      } else if (response.statusCode == 500) {
        print('Internal server error');
      } else {
        print('Failed to toggle like: ${response.statusCode}');
      }
    } catch (e) {
      print('Error toggling like: $e');
    }
  }

  VideoPlayerController? _getVideoController(Post post) {
    if (post.videoUrl == null) return null;

    if (!_videoControllers.containsKey(post.postId)) {
      _videoControllers[post.postId] = VideoPlayerController.networkUrl(
        Uri.parse(post.videoUrl!),
      );
      _videoControllers[post.postId]!.initialize().then((_) {
        setState(() {}); // Refresh UI when video is initialized
      });
    }

    return _videoControllers[post.postId];
  }

  Widget _buildVideoPlayer(Post post) {
    final controller = _getVideoController(post);

    if (controller == null) {
      return Container(
        height: 200,
        color: Colors.black,
        child: const Center(
          child: Text(
            'Video not available',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio:
          controller.value.isInitialized
              ? controller.value.aspectRatio
              : 16 / 9,
      child: Stack(
        children: [
          VideoPlayer(controller),
          if (!controller.value.isInitialized)
            const Center(child: CircularProgressIndicator()),
          Center(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  if (controller.value.isPlaying) {
                    controller.pause();
                  } else {
                    controller.play();
                  }
                });
              },
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'EcoHealth',
          style: TextStyle(
            fontFamily: 'Lexend',
            color: context.communityPostContent,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add, color: context.communityPostContent),
            onPressed: () {
              context.push('/create-post');
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          lastPostId = null;
          await _loadPosts();
        },
        child:
            posts.isEmpty && isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                  controller: _scrollController,
                  itemCount: posts.length + (isLoading ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == posts.length) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final post = posts[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 24.0),
                      child: _buildPost(post),
                    );
                  },
                ),
      ),
    );
  }

  Widget _buildPost(Post post) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.postButtonsColors,
                backgroundImage:
                    post.profilePictureUrl != null &&
                            post.profilePictureUrl!.isNotEmpty
                        ? NetworkImage(post.profilePictureUrl!)
                        : null,
                child:
                    (post.profilePictureUrl == null ||
                            post.profilePictureUrl!.isEmpty)
                        ? const Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 20,
                        )
                        : null,
              ),

              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.userName,
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        color: context.communityPostContent,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _getTimeAgo(post.createdAt),
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        color: AppColors.postButtonsColors,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              // Only show 3 dots if it's the user's own post
              if (post.userId == currentUserId)
                GestureDetector(
                  onTap: () => _showPostOptions(context, post),
                  child: Icon(
                    Icons.more_horiz,
                    color: context.communityPostContent,
                  ),
                ),
            ],
          ),
        ),

        // Content
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            post.textContent,
            style: TextStyle(
              fontFamily: 'Lexend',
              color: context.communityPostContent,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Media content
        if (post.hasMedia)
          Container(
            margin: const EdgeInsets.all(0),
            // height: MediaQuery.of(context).size.height * 0.4,
            child:
                post.hasVideo
                    ? Center(child: _buildVideoPlayer(post))
                    : Image.network(
                      post.imageUrl!,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.imageFallbackGradientColor2,
                                AppColors.imageFallbackGradientColor1,
                              ],
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.eco,
                              color: Colors.white,
                              size: 48,
                            ),
                          ),
                        );
                      },
                    ),
          ),

        const SizedBox(height: 16),

        // Actions
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Like button
              GestureDetector(
                onTap: () => _toggleLike(post),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      post.isLikedByUser
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color:
                          post.isLikedByUser
                              ? AppColors.postLikedColor
                              : AppColors.postButtonsColors,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      post.likesCount.toString(),
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        color: AppColors.postButtonsColors,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

              // Comment button
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () {
                      context.push(
                        '/comments',
                        extra: {
                          'userName': post.userName,
                          'postId': post.postId,
                          'postContent': post.textContent,
                          'userId': post.userId,
                          'createdAt': post.createdAt,
                          'commentsCount': post.commentsCount,
                          'imageUrl': post.imageUrl,
                          'profilePictureUrl': post.profilePictureUrl,
                          'hasVideo': post.hasVideo,
                          'videoUrl': post.videoUrl,
                        },
                      );
                    },
                    child: FaIcon(
                      FontAwesomeIcons.comment,
                      color: AppColors.postButtonsColors,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    post.commentsCount.toString(),
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      color: AppColors.postButtonsColors,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),

              // Share button
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FaIcon(
                    FontAwesomeIcons.paperPlane,
                    color: AppColors.postButtonsColors,
                    size: 19,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '0',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      color: AppColors.postButtonsColors,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Add this method to show the bottom sheet with post options
  void _showPostOptions(BuildContext context, Post post) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle indicator
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[600],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Delete option
              ListTile(
                leading: Icon(Icons.delete, color: Colors.red),
                title: Text(
                  'Delete Post',
                  style: TextStyle(
                    color: Colors.red,
                    fontFamily: 'Lexend',
                    fontSize: 16,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop(); // Close bottom sheet
                  _showDeleteConfirmation(context, post);
                },
              ),

            ],
          ),
        );
      },
    );
  }

  // Add this method to show delete confirmation dialog
  void _showDeleteConfirmation(BuildContext context, Post post) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: Text(
            'Delete Post',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Lexend',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Are you sure you want to delete this post? This action cannot be undone.',
            style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(true);
                _deletePost(post);
              },
              child: Text(
                'Delete',
                style: TextStyle(
                  color: Colors.red,
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // Add this method to handle post deletion
  Future<void> _deletePost(Post post) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();

      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      String url = 'https://bckn.bytespheredigital.com/api/feed/${post.postId}';

      final response = await http.delete(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Remove post from the list
        setState(() {
          posts.removeWhere((p) => p.postId == post.postId);
        });

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Post deleted successfully',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        throw Exception('Failed to delete post: ${response.statusCode}');
      }
    } catch (e) {
      print('Error deleting post: $e');

      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to delete post. Please try again.',
            style: TextStyle(fontFamily: 'Lexend'),
          ),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  // Widget _buildPost(Post post) {
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       // Header
  //       Padding(
  //         padding: const EdgeInsets.all(16),
  //         child: Row(
  //           children: [
  //             CircleAvatar(
  //               radius: 20,
  //               backgroundColor: AppColors.postButtonsColors,
  //               backgroundImage:
  //                   post.profilePictureUrl != null &&
  //                           post.profilePictureUrl!.isNotEmpty
  //                       ? NetworkImage(post.profilePictureUrl!)
  //                       : null,
  //               child:
  //                   (post.profilePictureUrl == null ||
  //                           post.profilePictureUrl!.isEmpty)
  //                       ? const Icon(
  //                         Icons.person,
  //                         color: Colors.white,
  //                         size: 20,
  //                       )
  //                       : null,
  //             ),

  //             const SizedBox(width: 12),
  //             Expanded(
  //               child: Column(
  //                 crossAxisAlignment: CrossAxisAlignment.start,
  //                 children: [
  //                   Text(
  //                     post.userName,
  //                     style: TextStyle(
  //                       fontFamily: 'Lexend',
  //                       color: context.communityPostContent,
  //                       fontSize: 16,
  //                       fontWeight: FontWeight.w600,
  //                     ),
  //                   ),
  //                   Text(
  //                     _getTimeAgo(post.createdAt),
  //                     style: TextStyle(
  //                       fontFamily: 'Lexend',
  //                       color: AppColors.postButtonsColors,
  //                       fontSize: 14,
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ),
  //             Icon(Icons.more_horiz, color: context.communityPostContent),
  //           ],
  //         ),
  //       ),

  //       // Content
  //       Padding(
  //         padding: const EdgeInsets.symmetric(horizontal: 16),
  //         child: Text(
  //           post.textContent,
  //           style: TextStyle(
  //             fontFamily: 'Lexend',
  //             color: context.communityPostContent,
  //             fontSize: 14,
  //             height: 1.4,
  //           ),
  //         ),
  //       ),

  //       const SizedBox(height: 16),

  //       // Media content
  //       if (post.hasMedia)
  //         Container(
  //           margin: const EdgeInsets.all(0),
  //           // height: MediaQuery.of(context).size.height * 0.4,
  //           child:
  //               post.hasVideo
  //                   ? Center(child: _buildVideoPlayer(post))
  //                   : Image.network(
  //                     post.imageUrl!,
  //                     width: double.infinity,
  //                     fit: BoxFit.cover,
  //                     errorBuilder: (context, error, stackTrace) {
  //                       return Container(
  //                         decoration: BoxDecoration(
  //                           gradient: LinearGradient(
  //                             begin: Alignment.topCenter,
  //                             end: Alignment.bottomCenter,
  //                             colors: [
  //                               AppColors.imageFallbackGradientColor2,
  //                               AppColors.imageFallbackGradientColor1,
  //                             ],
  //                           ),
  //                         ),
  //                         child: const Center(
  //                           child: Icon(
  //                             Icons.eco,
  //                             color: Colors.white,
  //                             size: 48,
  //                           ),
  //                         ),
  //                       );
  //                     },
  //                   ),
  //         ),

  //       const SizedBox(height: 16),

  //       // Actions
  //       Padding(
  //         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  //         child: Row(
  //           mainAxisAlignment: MainAxisAlignment.spaceAround,
  //           children: [
  //             // Like button
  //             GestureDetector(
  //               onTap: () => _toggleLike(post),
  //               child: Row(
  //                 mainAxisSize: MainAxisSize.min,
  //                 children: [
  //                   Icon(
  //                     post.isLikedByUser
  //                         ? Icons.favorite
  //                         : Icons.favorite_border,
  //                     color:
  //                         post.isLikedByUser
  //                             ? AppColors.postLikedColor
  //                             : AppColors.postButtonsColors,
  //                     size: 20,
  //                   ),
  //                   const SizedBox(width: 6),
  //                   Text(
  //                     post.likesCount.toString(),
  //                     style: TextStyle(
  //                       fontFamily: 'Lexend',
  //                       color: AppColors.postButtonsColors,
  //                       fontSize: 14,
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ),

  //             // Comment button
  //             Row(
  //               mainAxisSize: MainAxisSize.min,
  //               children: [
  //                 GestureDetector(
  //                   onTap: () {
  //                     context.push(
  //                       '/comments',
  //                       extra: {
  //                         'userName': post.userName,
  //                         'postId': post.postId,
  //                         'postContent': post.textContent,
  //                         'userId': post.userId,
  //                         'createdAt': post.createdAt,
  //                         'commentsCount': post.commentsCount,
  //                         'imageUrl': post.imageUrl,
  //                         'profilePictureUrl': post.profilePictureUrl,
  //                         'hasVideo': post.hasVideo,
  //                         'videoUrl': post.videoUrl,
  //                       },
  //                     );
  //                   },
  //                   child: FaIcon(
  //                     FontAwesomeIcons.comment,
  //                     color: AppColors.postButtonsColors,
  //                     size: 19,
  //                   ),
  //                 ),
  //                 const SizedBox(width: 6),
  //                 Text(
  //                   post.commentsCount.toString(),
  //                   style: TextStyle(
  //                     fontFamily: 'Lexend',
  //                     color: AppColors.postButtonsColors,
  //                     fontSize: 14,
  //                   ),
  //                 ),
  //               ],
  //             ),

  //             // Share button
  //             Row(
  //               mainAxisSize: MainAxisSize.min,
  //               children: [
  //                 FaIcon(
  //                   FontAwesomeIcons.paperPlane,
  //                   color: AppColors.postButtonsColors,
  //                   size: 19,
  //                 ),
  //                 const SizedBox(width: 6),
  //                 Text(
  //                   '0',
  //                   style: TextStyle(
  //                     fontFamily: 'Lexend',
  //                     color: AppColors.postButtonsColors,
  //                     fontSize: 14,
  //                   ),
  //                 ),
  //               ],
  //             ),
  //           ],
  //         ),
  //       ),
  //     ],
  //   );
  // }
}
