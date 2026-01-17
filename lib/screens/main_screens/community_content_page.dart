import 'dart:convert';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/core/provider/community_provider.dart';
import 'package:ecohealth/models/community_models.dart';
import 'package:ecohealth/models/post_filter_state.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/widgets/animated_post_actions.dart';
import 'package:ecohealth/widgets/points_widget.dart';
import 'package:ecohealth/widgets/report_dialog.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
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
  int sharesCount;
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
    this.sharesCount = 0,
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
      sharesCount: json['sharesCount'] ?? 0,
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

// Feed option for the swipeable card
class _FeedOption {
  final String? id;
  final String name;
  final String subtitle;
  final IconData icon;
  final Color color;

  _FeedOption({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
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

  // Community selection state (null = global feed)
  String? _selectedCommunityId;

  // Post sort order
  PostSortOrder _sortOrder = PostSortOrder.newest;

  // PageController for swipeable feed card
  late PageController _feedPageController;
  int _currentFeedPage = 0;

  @override
  void initState() {
    super.initState();
    _feedPageController = PageController(viewportFraction: 0.92);
    _loadPosts();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _feedPageController.dispose();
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

    setState(() {
      isLoading = true;
    });

    try {
      // Fetch posts first (critical path)
      final response = await _fetchPosts(communityId: _selectedCommunityId);

      // Fetch user profile separately (non-critical, don't block on failure)
      Map<String, dynamic>? freshProfile;
      try {
        freshProfile = await ApiService.getUserProfile();
      } catch (profileError) {
        // Profile fetch failed, but we can continue with posts
        debugPrint('Profile fetch failed: $profileError');
      }

      if (!mounted) return;

      setState(() {
        if (freshProfile != null) {
          userProfile = freshProfile;
          currentUserId = userProfile?['uid'] ?? userProfile?['userId'] ?? '';
        }
        posts = response.posts;
        hasMore = response.hasMore;
        lastPostId = response.lastPostId;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        lastPostId = null; // Reset to allow retry from beginning
        hasMore = true; // Allow retry
      });
      _showError('Failed to load posts: $e');
    }
  }

  Future<void> _loadMorePosts() async {
    if (isLoading || !hasMore) return;

    setState(() {
      isLoading = true;
    });

    try {
      final response = await _fetchPosts(
        lastPostId: lastPostId,
        communityId: _selectedCommunityId,
      );
      if (!mounted) return;
      setState(() {
        posts.addAll(response.posts);
        hasMore = response.hasMore;
        lastPostId = response.lastPostId;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        // Don't reset lastPostId here - keep current position for retry
      });
      _showError('Failed to load more posts: $e');
    }
  }

  void _selectCommunity(String? communityId) {
    if (_selectedCommunityId == communityId) return;

    // Dispose old video controllers when switching communities
    for (var controller in _videoControllers.values) {
      controller.dispose();
    }
    _videoControllers.clear();

    setState(() {
      _selectedCommunityId = communityId;
      posts = [];
      lastPostId = null;
      hasMore = true;
      isLoading = false; // Reset loading state to ensure _loadPosts triggers
    });

    _loadPosts();
  }

  void _changeSortOrder(PostSortOrder newOrder) {
    if (_sortOrder == newOrder) return;

    // Dispose old video controllers when changing sort
    for (var controller in _videoControllers.values) {
      controller.dispose();
    }
    _videoControllers.clear();

    setState(() {
      _sortOrder = newOrder;
      posts = [];
      lastPostId = null;
      hasMore = true;
      isLoading = false;
    });

    _loadPosts();
  }

  Future<FeedResponse> _fetchPosts({String? lastPostId, String? communityId}) async {
    final accessToken = await TokenManager.getValidAccessToken();

    if (accessToken == null) {
      throw Exception('No valid access token available');
    }

    String url =
        'https://bckn.bytespheredigital.com/api/feed/posts?limit=$limit';
    if (lastPostId != null) {
      url += '&lastPostId=$lastPostId';
    }
    if (communityId != null) {
      url += '&communityId=$communityId';
    }
    // Add sort parameter
    url += '&sort=${_sortOrder.name}';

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

  Widget _buildSkeletonLoading() {
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 24.0),
          child: _buildSkeletonPost(),
        );
      },
    );
  }

  Widget _buildSkeletonPost() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header skeleton
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar skeleton
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.trackCardBorder,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name skeleton
                    Container(
                      width: 120,
                      height: 14,
                      decoration: BoxDecoration(
                        color: context.trackCardBorder,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Time skeleton
                    Container(
                      width: 40,
                      height: 12,
                      decoration: BoxDecoration(
                        color: context.trackCardBorder,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Content skeleton
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                height: 14,
                decoration: BoxDecoration(
                  color: context.trackCardBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: MediaQuery.of(context).size.width * 0.7,
                height: 14,
                decoration: BoxDecoration(
                  color: context.trackCardBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: MediaQuery.of(context).size.width * 0.5,
                height: 14,
                decoration: BoxDecoration(
                  color: context.trackCardBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Actions skeleton
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Container(
                width: 60,
                height: 24,
                decoration: BoxDecoration(
                  color: context.trackCardBorder,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              Container(
                width: 60,
                height: 24,
                decoration: BoxDecoration(
                  color: context.trackCardBorder,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              Container(
                width: 60,
                height: 24,
                decoration: BoxDecoration(
                  color: context.trackCardBorder,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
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
    final postIndex = posts.indexWhere((p) => p.postId == post.postId);
    if (postIndex == -1) return;

    final currentPost = posts[postIndex];
    final wasLiked = currentPost.isLikedByUser;

    // Optimistic update - update UI immediately for instant feedback
    setState(() {
      final updatedPost = Post(
        postId: currentPost.postId,
        userId: currentPost.userId,
        userName: currentPost.userName,
        textContent: currentPost.textContent,
        createdAt: currentPost.createdAt,
        likesCount: wasLiked
            ? currentPost.likesCount - 1
            : currentPost.likesCount + 1,
        commentsCount: currentPost.commentsCount,
        likedBy: wasLiked
            ? currentPost.likedBy.where((id) => id != currentUserId).toList()
            : [...currentPost.likedBy, currentUserId],
        imageUrl: currentPost.imageUrl,
        profilePictureUrl: currentPost.profilePictureUrl,
        videoUrl: currentPost.videoUrl,
        mediaType: currentPost.mediaType,
        isLikedByUser: !wasLiked,
        recentComments: currentPost.recentComments,
        hasMoreComments: currentPost.hasMoreComments,
      );
      posts[postIndex] = updatedPost;
    });

    // Make API call in background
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

      // If API call failed, revert the optimistic update
      if (response.statusCode != 200) {
        _revertLike(postIndex, currentPost);
      }
    } catch (e) {
      // Revert on error
      _revertLike(postIndex, currentPost);
    }
  }

  void _revertLike(int postIndex, Post originalPost) {
    if (postIndex >= 0 && postIndex < posts.length) {
      setState(() {
        posts[postIndex] = originalPost;
      });
    }
  }

  Future<void> _sharePost(Post post, BuildContext context) async {
    final String shareText = '${post.userName} on EcoCue:\n\n"${post.textContent}"\n\nJoin EcoCue to connect with eco-conscious people!\n\nDownload & Explore: https://linktr.ee/EcoCue';

    // Get the render box for iOS share sheet positioning
    final box = context.findRenderObject() as RenderBox?;
    final sharePositionOrigin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : null;

    // Show the share sheet
    final result = await Share.share(
      shareText,
      subject: 'Check out this post on EcoCue',
      sharePositionOrigin: sharePositionOrigin,
    );

    // Track the share on the backend only if user actually shared
    if (result.status == ShareResultStatus.success) {
      _trackShareOnBackend(post);
    }
  }

  Future<void> _trackShareOnBackend(Post post) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) return;

      final response = await http.post(
        Uri.parse('https://bckn.bytespheredigital.com/api/feed/${post.postId}/share'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final newSharesCount = data['sharesCount'] ?? (post.sharesCount + 1);

        // Update the local post state
        setState(() {
          final postIndex = posts.indexWhere((p) => p.postId == post.postId);
          if (postIndex != -1) {
            posts[postIndex].sharesCount = newSharesCount;
          }
        });
      }
    } catch (e) {
      // Silently fail - sharing worked, just tracking failed
      print('Failed to track share: $e');
    }
  }

  VideoPlayerController? _getVideoController(Post post) {
    if (post.videoUrl == null) return null;

    if (!_videoControllers.containsKey(post.postId)) {
      try {
        _videoControllers[post.postId] = VideoPlayerController.networkUrl(
          Uri.parse(post.videoUrl!),
        );
        
        // Add error listener
        _videoControllers[post.postId]!.addListener(() {
          if (_videoControllers[post.postId]!.value.hasError) {
            print('Video player error for post ${post.postId}: ${_videoControllers[post.postId]!.value.errorDescription}');
            if (mounted) setState(() {});
          }
        });
        
        _videoControllers[post.postId]!.initialize().then((_) {
          if (mounted && !_videoControllers[post.postId]!.value.hasError) {
            setState(() {}); // Refresh UI when video is initialized
          }
        }).catchError((error) {
          print('Error initializing video for post ${post.postId}: $error');
          if (mounted) setState(() {});
        });
      } catch (e) {
        print('Error setting up video controller for post ${post.postId}: $e');
        return null;
      }
    }

    return _videoControllers[post.postId];
  }

  Widget _buildVideoPlayer(Post post) {
    final controller = _getVideoController(post);

    if (controller == null || controller.value.hasError) {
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
          if (controller.value.isInitialized && !controller.value.hasError)
            VideoPlayer(controller),
          if (!controller.value.isInitialized)
            const Center(child: CircularProgressIndicator()),
          if (controller.value.hasError)
            const Center(
              child: Text(
                'Video not available',
                style: TextStyle(color: Colors.white),
              ),
            ),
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
        backgroundColor: context.dashboardBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'EcoCue',
          style: TextStyle(
            fontFamily: 'Lexend',
            color: context.communityPostContent,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          // EcoPoints widget with animations
          const Padding(
            padding: EdgeInsets.only(right: 8),
            child: AnimatedEcoPointsWidget(showFloatingPoints: true),
          ),
          IconButton(
            icon: Icon(Icons.add, color: context.communityPostContent),
            onPressed: () async {
              final ecoPointsProvider = context.read<EcoPointsProvider>();
              final result = await context.push<Map<String, dynamic>>('/create-post');
              // If a post was created, refresh and trigger animation
              if (result != null && result['created'] == true) {
                // Trigger animation with gamification data after returning
                if (result['gamification'] != null && mounted) {
                  ecoPointsProvider.updateFromApiResponse({
                    'gamification': result['gamification'],
                  });
                }

                lastPostId = null;
                await _loadPosts();
                // Scroll to top to show the new post
                if (_scrollController.hasClients) {
                  _scrollController.animateTo(
                    0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                  );
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Swipeable feed card with community info, sort dropdown, and page indicators
          _buildFeedCard(),
          // Posts list
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                lastPostId = null;
                await _loadPosts();
              },
              child:
                  posts.isEmpty && isLoading
                      ? _buildSkeletonLoading()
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
                    return AnimatedPostCard(
                      index: index,
                      delay: const Duration(milliseconds: 80),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 24.0),
                        child: _buildPost(post),
                      ),
                    );
                  },
                ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedCard() {
    return Consumer<CommunityProvider>(
      builder: (context, provider, child) {
        // Build list of feed options: Global + user's communities
        final feedOptions = <_FeedOption>[
          _FeedOption(
            id: null,
            name: 'Global Feed',
            subtitle: 'Posts from everyone',
            icon: Icons.public,
            color: context.startButtonChallengesPage,
          ),
          ...provider.myCommunities.map((c) => _FeedOption(
                id: c.id,
                name: c.name,
                subtitle: '${c.memberCount} members',
                icon: c.type.icon,
                color: c.type.color,
              )),
        ];

        // Find current page index based on selected community
        final currentIndex = feedOptions.indexWhere(
          (f) => f.id == _selectedCommunityId,
        );
        final safeIndex = currentIndex >= 0 ? currentIndex : 0;

        // Sync page controller if needed (e.g., after external selection)
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_feedPageController.hasClients &&
              _feedPageController.page?.round() != safeIndex) {
            _feedPageController.animateToPage(
              safeIndex,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          }
        });

        return Column(
          children: [
            // Swipeable feed cards
            SizedBox(
              height: 100,
              child: PageView.builder(
                controller: _feedPageController,
                itemCount: feedOptions.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentFeedPage = index;
                  });
                  // Select the community when swiping
                  final newCommunityId = feedOptions[index].id;
                  if (newCommunityId != _selectedCommunityId) {
                    _selectCommunity(newCommunityId);
                  }
                },
                itemBuilder: (context, index) {
                  final option = feedOptions[index];
                  final isSelected = index == safeIndex;
                  return _buildSingleFeedCard(
                    option: option,
                    isSelected: isSelected,
                    onTap: () => _showCommunityChooser(feedOptions),
                    totalCount: feedOptions.length,
                  );
                },
              ),
            ),
            // Page indicators (dots)
            const SizedBox(height: 8),
            _buildPageIndicators(feedOptions.length, safeIndex),
          ],
        );
      },
    );
  }

  Widget _buildSingleFeedCard({
    required _FeedOption option,
    required bool isSelected,
    required VoidCallback onTap,
    required int totalCount,
  }) {
    final isDark = context.isDarkMode;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              option.color.withValues(alpha: isDark ? 0.3 : 0.18),
              option.color.withValues(alpha: isDark ? 0.12 : 0.06),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: option.color.withValues(alpha: isSelected ? 0.5 : 0.25),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: option.color.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            // Large icon with animation
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: option.color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: option.color.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
              child: Icon(option.icon, color: option.color, size: 24),
            ),
            const SizedBox(width: 14),
            // Name and subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    option.name,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: context.communityPostContent,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        option.subtitle,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          color: context.profileSubtitleText,
                        ),
                      ),
                      if (totalCount > 1) ...[
                        const SizedBox(width: 8),
                        // Swipe hint
                        Icon(
                          Icons.swipe,
                          size: 14,
                          color: context.profileSubtitleText.withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Swipe',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 10,
                            color: context.profileSubtitleText.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // Sort dropdown
            _buildSortDropdown(),
          ],
        ),
      ),
    );
  }

  Widget _buildPageIndicators(int count, int currentIndex) {
    if (count <= 1) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (index) {
        final isActive = index == currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: isActive ? 20 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: isActive
                ? context.startButtonChallengesPage
                : context.profileSubtitleText.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }

  void _showCommunityChooser(List<_FeedOption> options) {
    final isDark = context.isDarkMode;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.6,
        ),
        decoration: BoxDecoration(
          color: context.dashboardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: context.profileSubtitleText.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  Text(
                    'Choose Feed',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: context.communityPostContent,
                    ),
                  ),
                  const Spacer(),
                  // Discover more button
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      context.push('/community-discovery');
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: context.startButtonChallengesPage
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.explore,
                            size: 16,
                            color: context.startButtonChallengesPage,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Discover',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.startButtonChallengesPage,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: context.profileSubtitleText.withValues(alpha: 0.15),
            ),
            // Community list
            Flexible(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final option = options[index];
                  final isSelected = option.id == _selectedCommunityId;

                  return Material(
                    color: isSelected
                        ? option.color.withValues(alpha: isDark ? 0.15 : 0.1)
                        : Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(ctx);
                        if (option.id != _selectedCommunityId) {
                          // Animate to the selected page
                          final pageIndex = options.indexWhere(
                            (o) => o.id == option.id,
                          );
                          _feedPageController.animateToPage(
                            pageIndex,
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeOutCubic,
                          );
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            // Icon
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: option.color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                option.icon,
                                color: option.color,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            // Text
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    option.name,
                                    style: TextStyle(
                                      fontFamily: 'Lexend',
                                      fontSize: 15,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color: context.communityPostContent,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    option.subtitle,
                                    style: TextStyle(
                                      fontFamily: 'Lexend',
                                      fontSize: 12,
                                      color: context.profileSubtitleText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Check mark
                            if (isSelected)
                              Icon(
                                Icons.check_circle,
                                color: option.color,
                                size: 22,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
          ],
        ),
      ),
    );
  }

  Widget _buildSortDropdown() {
    final isDark = context.isDarkMode;

    return PopupMenuButton<PostSortOrder>(
      initialValue: _sortOrder,
      onSelected: _changeSortOrder,
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: context.dashboardBackground,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : Colors.black.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.15)
                : Colors.black.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _sortOrder.icon,
              size: 14,
              color: context.profileSubtitleText,
            ),
            const SizedBox(width: 4),
            Text(
              _sortOrder.displayName,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: context.profileSubtitleText,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.arrow_drop_down,
              size: 16,
              color: context.profileSubtitleText,
            ),
          ],
        ),
      ),
      itemBuilder: (context) => PostSortOrder.values.map((option) {
        final isSelected = option == _sortOrder;
        return PopupMenuItem<PostSortOrder>(
          value: option,
          child: Row(
            children: [
              Icon(
                option.icon,
                size: 18,
                color: isSelected
                    ? context.startButtonChallengesPage
                    : context.profileSubtitleText,
              ),
              const SizedBox(width: 10),
              Text(
                option.displayName,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected
                      ? context.startButtonChallengesPage
                      : context.communityPostContent,
                ),
              ),
              if (isSelected) ...[
                const Spacer(),
                Icon(
                  Icons.check,
                  size: 18,
                  color: context.startButtonChallengesPage,
                ),
              ],
            ],
          ),
        );
      }).toList(),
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
              // Show options menu for all posts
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

        // Media content with double-tap to like
        if (post.hasMedia)
          DoubleTapLikeOverlay(
            isLiked: post.isLikedByUser,
            onDoubleTap: () => _toggleLike(post),
            child: Container(
              margin: const EdgeInsets.all(0),
              child:
                  post.hasVideo
                      ? Center(child: _buildVideoPlayer(post))
                      : Image.network(
                        post.imageUrl!,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            height: 200,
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
          ),

        const SizedBox(height: 16),

        // Animated Actions
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Animated Like button
              AnimatedLikeButton(
                isLiked: post.isLikedByUser,
                likeCount: post.likesCount,
                onTap: () => _toggleLike(post),
              ),

              // Animated Comment button
              AnimatedCommentButton(
                commentCount: post.commentsCount,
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
              ),

              // Animated Share button
              Builder(
                builder: (buttonContext) => AnimatedShareButton(
                  shareCount: post.sharesCount,
                  onTap: () => _sharePost(post, buttonContext),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Show the bottom sheet with post options
  void _showPostOptions(BuildContext context, Post post) {
    final isOwnPost = post.userId == currentUserId;

    showModalBottomSheet(
      context: context,
      backgroundColor: context.dashboardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext bottomSheetContext) {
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
                  color: context.postButtonsColors,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),

              // Report option (for other users' posts)
              if (!isOwnPost)
                ListTile(
                  leading: Icon(
                    Icons.flag_outlined,
                    color: AppColors.postLikedColor,
                  ),
                  title: Text(
                    'Report Post',
                    style: TextStyle(
                      color: context.signUpTextHeader,
                      fontFamily: 'Lexend',
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Text(
                    'Report inappropriate content',
                    style: TextStyle(
                      color: context.dashboardEcoTipText,
                      fontFamily: 'Lexend',
                      fontSize: 12,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(bottomSheetContext).pop();
                    ReportDialog.show(
                      context: context,
                      postId: post.postId,
                      onReportSubmitted: ({bool postRemoved = false}) {
                        if (postRemoved) {
                          // Remove the post from the local list since it was auto-deleted
                          setState(() {
                            posts.removeWhere((p) => p.postId == post.postId);
                          });
                        }
                      },
                    );
                  },
                ),

              // Delete option (for own posts)
              if (isOwnPost)
                ListTile(
                  leading: Icon(Icons.delete_outline, color: AppColors.postLikedColor),
                  title: Text(
                    'Delete Post',
                    style: TextStyle(
                      color: AppColors.postLikedColor,
                      fontFamily: 'Lexend',
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Text(
                    'Permanently remove this post',
                    style: TextStyle(
                      color: context.dashboardEcoTipText,
                      fontFamily: 'Lexend',
                      fontSize: 12,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(bottomSheetContext).pop();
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
}
