import 'dart:convert';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

// Comment model for the comments page
class CommentDetail {
  final String commentId;
  final String userId;
  final String textContent;
  final DateTime createdAt;
  final String userName;
  final String? userProfilePicture;

  CommentDetail({
    required this.commentId,
    required this.userId,
    required this.textContent,
    required this.createdAt,
    required this.userName,
    this.userProfilePicture,
  });

  factory CommentDetail.fromJson(Map<String, dynamic> json) {
    return CommentDetail(
      commentId: json['commentId'],
      userId: json['userId'],
      textContent: json['textContent'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        json['createdAt']['_seconds'] * 1000 +
            (json['createdAt']['_nanoseconds'] / 1000000).round(),
      ),
      userName: json['userName'] ?? json['userId'], // Fallback to userId if userName is null
      userProfilePicture: json['userProfilePicture'],
    );
  }
}

// Comments response model
class CommentsResponse {
  final List<CommentDetail> comments;
  final bool hasMore;
  final String? lastCommentId;

  CommentsResponse({
    required this.comments,
    required this.hasMore,
    this.lastCommentId,
  });

  factory CommentsResponse.fromJson(Map<String, dynamic> json) {
    return CommentsResponse(
      comments: (json['comments'] as List)
          .map((comment) => CommentDetail.fromJson(comment))
          .toList(),
      hasMore: json['hasMore'] ?? false,
      lastCommentId: json['lastCommentId'],
    );
  }
}

class CommentsPage extends StatefulWidget {
  final String postId;
  final String postContent;
  final String userId;
  final String userName;
  final DateTime createdAt;
  final int initialCommentsCount;
  final String? imageUrl;
  final String? profilePictureUrl;
  final String? videoUrl;

  const CommentsPage({
    super.key,
    required this.postId,
    required this.postContent,
    required this.userName,
    required this.userId,
    required this.createdAt,
    required this.initialCommentsCount,
    this.imageUrl, 
    this.videoUrl, this.profilePictureUrl, 
  });

  @override
  State<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  List<CommentDetail> comments = [];
  bool isLoading = false;
  bool hasMore = true;
  bool hasVideo = false;
  String? lastCommentId;
  int limit = 10;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _commentController = TextEditingController();
  bool isSubmittingComment = false;
  int commentsCount = 0;
  String currentUserId = '';
  Map<String, dynamic>? userProfile;

  // Add variables for preset comments
  Map<String, String> presetComments = {};
  bool isLoadingPresets = false;

  @override
  void initState() {
    super.initState();
    commentsCount = widget.initialCommentsCount;
    _loadComments();
    _loadPresetComments();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!isLoading && hasMore) {
        _loadMoreComments();
      }
    }
  }

  Future<void> _loadComments() async {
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
      final response = await _fetchComments();
      setState(() {
        comments = response.comments;
        hasMore = response.hasMore;
        lastCommentId = response.lastCommentId;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      _showError('Failed to load comments: $e');
    }
  }

  Future<void> _loadMoreComments() async {
    if (isLoading || !hasMore) return;

    setState(() {
      isLoading = true;
    });

    try {
      final response = await _fetchComments(lastCommentId: lastCommentId);
      setState(() {
        comments.addAll(response.comments);
        hasMore = response.hasMore;
        lastCommentId = response.lastCommentId;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      _showError('Failed to load more comments: $e');
    }
  }

  Future<CommentsResponse> _fetchComments({String? lastCommentId}) async {
    final accessToken = await TokenManager.getValidAccessToken();

    if (accessToken == null) {
      throw Exception('No valid access token available');
    }

    String url =
        'https://bckn.bytespheredigital.com/api/feed/${widget.postId}/comments?limit=$limit';
    if (lastCommentId != null) {
      url += '&lastCommentId=$lastCommentId';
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
      return CommentsResponse.fromJson(jsonData);
    } else {
      throw Exception('Failed to load comments: ${response.statusCode}');
    }
  }

  // Add method to load preset comments
  Future<void> _loadPresetComments() async {
    setState(() {
      isLoadingPresets = true;
    });

    try {
      final accessToken = await TokenManager.getValidAccessToken();

      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.get(
        Uri.parse('https://bckn.bytespheredigital.com/api/feed/allcomments'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final commentsData = jsonData['data']['comments'] as Map<String, dynamic>;
        
        setState(() {
          presetComments = commentsData.cast<String, String>();
          isLoadingPresets = false;
        });
      } else {
        throw Exception('Failed to load preset comments: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        isLoadingPresets = false;
      });
      _showError('Failed to load preset comments: $e');
    }
  }

  // Update submit comment method to accept preset comment
  Future<void> _submitPresetComment(String commentText) async {
    if (commentText.trim().isEmpty || isSubmittingComment) return;

    setState(() {
      isSubmittingComment = true;
    });

    try {
      final accessToken = await TokenManager.getValidAccessToken();

      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.post(
        Uri.parse('https://bckn.bytespheredigital.com/api/feed/${widget.postId}/comment'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'textContent': commentText.trim(),
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        // Increment comments count
        setState(() {
          commentsCount++;
        });

        // Reload comments to show the new one
        await _loadComments();
        
        // Scroll to top to show the new comment
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        throw Exception('Failed to post comment: ${response.statusCode}');
      }
    } catch (e) {
      _showError('Failed to post comment: $e');
    } finally {
      setState(() {
        isSubmittingComment = false;
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'now';
    }
  }

  Widget _buildProfileAvatar({String? profilePictureUrl, double radius = 20}) {
    if (profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: NetworkImage(profilePictureUrl),
        onBackgroundImageError: (exception, stackTrace) {
        },
        child: null,
      );
    } else {
      return CircleAvatar(
        radius: radius,
        backgroundColor: Colors.grey[300],
        child: Icon(
          Icons.person,
          color: Colors.grey[600],
          size: radius,
        ),
      );
    }
  }

  Widget _buildOriginalPost() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: context.dashboardBackground,
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.withAlpha(51),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildProfileAvatar(radius: 20, profilePictureUrl: widget.profilePictureUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.userName, // You might want to pass userName for the original post as well
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: context.communityPostContent,
                      ),
                    ),
                    Text(
                      _getTimeAgo(widget.createdAt),
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 12,
                        color: context.communityPostContent.withAlpha(153),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            widget.postContent,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.communityPostContent,
              height: 1.4,
            ),
          ),
          // Show image if available
          if (widget.imageUrl != null || widget.videoUrl != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                widget.imageUrl!,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 200,
                    color: Colors.grey[200],
                    child: const Icon(Icons.error),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

Widget _buildCommentItem(CommentDetail comment) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildProfileAvatar(
          profilePictureUrl: comment.userProfilePicture,
          radius: 16,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    comment.userName,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: context.communityPostContent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _getTimeAgo(comment.createdAt),
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 11,
                      color: context.communityPostContent.withAlpha(153),
                    ),
                  ),
                  const Spacer(),
                  // Only show 3 dots if it's the user's own comment
                  if (comment.userId == currentUserId)
                    GestureDetector(
                      onTap: () => _showCommentOptions(context, comment),
                      child: Icon(
                        Icons.more_horiz,
                        color: context.communityPostContent.withAlpha(153),
                        size: 16,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                comment.textContent,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 13,
                  color: context.communityPostContent,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

// Add this method to show the bottom sheet with comment options
void _showCommentOptions(BuildContext context, CommentDetail comment) {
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
            const SizedBox(height: 20),
            
            // Delete option
            ListTile(
              leading: Icon(
                Icons.delete,
                color: Colors.red,
              ),
              title: Text(
                'Delete Comment',
                style: TextStyle(
                  color: Colors.red,
                  fontFamily: 'Lexend',
                  fontSize: 16,
                ),
              ),
              onTap: () {
                Navigator.of(context).pop(); // Close bottom sheet
                _showDeleteCommentConfirmation(context, comment);
              },
            ),
            
            const SizedBox(height: 10),
          ],
        ),
      );
    },
  );
}

// Add this method to show delete confirmation dialog for comments
void _showDeleteCommentConfirmation(BuildContext context, CommentDetail comment) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        backgroundColor: Colors.grey[900],
        title: Text(
          'Delete Comment',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Lexend',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to delete this comment? This action cannot be undone.',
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
              _deleteComment(comment);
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

// Add this method to handle comment deletion
Future<void> _deleteComment(CommentDetail comment) async {
  try {
    final accessToken = await TokenManager.getValidAccessToken();

    if (accessToken == null) {
      throw Exception('No valid access token available');
    }

    // You'll need to replace 'postId' with the actual post ID variable from your comments page
    String url = 'https://bckn.bytespheredigital.com/api/feed/${widget.postId}/comments/${comment.commentId}';

    final response = await http.delete(
      Uri.parse(url),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      // Remove comment from the list
      setState(() {
        comments.removeWhere((c) => c.commentId == comment.commentId);
        // Also decrease comment count if you're tracking it
        // commentsCount = commentsCount - 1;
      });

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Comment deleted successfully',
            style: TextStyle(fontFamily: 'Lexend'),
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      throw Exception('Failed to delete comment: ${response.statusCode}');
    }
  } catch (e) {
    print('Error deleting comment: $e');
    
    // Show error message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Failed to delete comment. Please try again.',
          style: TextStyle(fontFamily: 'Lexend'),
        ),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 2),
      ),
    );
  }
}  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        leading: AppBarIconButton(),
        title: AppBarHeader(),
      ),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                // Original post as a sliver
                SliverToBoxAdapter(
                  child: _buildOriginalPost(),
                ),
                
                // Comments count header
                if (commentsCount > 0)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '$commentsCount ${commentsCount == 1 ? 'Comment' : 'Comments'}',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: context.communityPostContent,
                          ),
                        ),
                      ),
                    ),
                  ),
                
                // Comments list or empty state
                if (comments.isEmpty && isLoading)
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (comments.isEmpty)
                  SliverFillRemaining(
                    child: Center(
                      child: Text(
                        'No comments yet.\nBe the first to comment!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          color: context.communityPostContent.withAlpha(153),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (index == comments.length) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16.0),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }
                        return _buildCommentItem(comments[index]);
                      },
                      childCount: comments.length + (isLoading ? 1 : 0),
                    ),
                  ),
              ],
            ),
          ),
          _buildPresetCommentsInput(),
        ],
      ),
    );
  }

  Widget _buildPresetCommentsInput() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: context.dashboardBackground,
        border: Border(
          top: BorderSide(
            color: Colors.grey.withAlpha(51),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header for preset comments
            if (presetComments.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Text(
                  'Quick Comments',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: context.communityPostContent,
                  ),
                ),
              ),
            
            // Horizontal scrollable preset comments
            if (isLoadingPresets)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20.0),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (presetComments.isNotEmpty)
              SizedBox(
                height: 80,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: presetComments.length,
                  itemBuilder: (context, index) {
                    final entry = presetComments.entries.elementAt(index);
                    return Padding(
                      padding: const EdgeInsets.only(right: 12.0),
                      child: GestureDetector(
                        onTap: isSubmittingComment 
                          ? null 
                          : () => _submitPresetComment(entry.value),
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: context.profileTextFieldBackground,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.grey.withAlpha(51),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            entry.value,
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              color: Colors.black,
                              fontSize: 13,
                              height: 1.3,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(
                  'No preset comments available',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.communityPostContent.withAlpha(153),
                    fontSize: 14,
                  ),
                ),
              ),
            
            // Loading indicator when submitting
            if (isSubmittingComment)
              const Padding(
                padding: EdgeInsets.only(top: 12.0),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AppBarHeader extends StatelessWidget {
  const AppBarHeader({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      'Comments',
      style: TextStyle(
        fontFamily: 'Lexend',
        color: context.communityPostContent,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class AppBarIconButton extends StatelessWidget {
  const AppBarIconButton({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        Icons.arrow_back,
        color: context.communityPostContent,
      ),
      onPressed: () => context.pop(),
    );
  }
}