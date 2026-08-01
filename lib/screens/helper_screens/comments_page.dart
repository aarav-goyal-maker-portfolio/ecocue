import 'package:ecohealth/widgets/common/app_snack_bar.dart';
import 'dart:convert';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/content_moderation_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/services/timed_http.dart' as http;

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

  // Free text comment input
  bool isCheckingModeration = false;
  String? moderationError;

  @override
  void initState() {
    super.initState();
    commentsCount = widget.initialCommentsCount;
    _loadComments();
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

    setState(() {
      isLoading = true;
    });

    try {
      // Fetch user profile and comments in parallel for faster loading
      final results = await Future.wait([
        ApiService.getUserProfile(),
        _fetchComments(),
      ]);

      final freshProfile = results[0] as Map<String, dynamic>?;
      final response = results[1] as CommentsResponse;

      setState(() {
        if (freshProfile != null) {
          userProfile = freshProfile;
          currentUserId = userProfile?['uid'] ?? userProfile?['userId'] ?? 'currentUserId';
        }
        comments = response.comments;
        hasMore = response.hasMore;
        lastCommentId = response.lastCommentId;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      _showError("Couldn't load comments. Please check your connection and try again.");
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
      _showError("Couldn't load more comments. Please try again.");
    }
  }

  Future<CommentsResponse> _fetchComments({String? lastCommentId}) async {
    final accessToken = await TokenManager.getValidAccessToken();

    if (accessToken == null) {
      throw Exception('No valid access token available');
    }

    String url =
        '${ApiService.baseUrl}/api/feed/${widget.postId}/comments?limit=$limit';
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

  // Submit free-form comment with moderation checks
  Future<void> _submitFreeComment() async {
    final commentText = _commentController.text.trim();
    if (commentText.isEmpty || isSubmittingComment || isCheckingModeration) return;

    setState(() {
      isCheckingModeration = true;
      moderationError = null;
    });

    // Run local moderation check first
    final localCheck = ContentModerationService.quickLocalCheck(commentText);
    if (!localCheck.isAllowed) {
      setState(() {
        moderationError = localCheck.reason;
        isCheckingModeration = false;
      });
      return;
    }

    setState(() {
      isCheckingModeration = false;
      isSubmittingComment = true;
    });

    try {
      final accessToken = await TokenManager.getValidAccessToken();

      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.post(
        Uri.parse('${ApiService.baseUrl}/api/feed/${widget.postId}/comment'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'textContent': commentText,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        _commentController.clear();
        setState(() {
          commentsCount++;
          moderationError = null;
        });

        await _loadComments();

        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else if (response.statusCode == 400) {
        final data = json.decode(response.body);
        setState(() {
          moderationError = data['message'] ?? 'Comment violates community guidelines';
        });
      } else {
        throw Exception('Failed to post comment: ${response.statusCode}');
      }
    } catch (e) {
      _showError("Couldn't post your comment. Please try again.");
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
        color: context.eco.background,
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
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: context.eco.textBody,
                      ),
                    ),
                    Text(
                      _getTimeAgo(widget.createdAt),
                      style: TextStyle(
                        fontSize: 12,
                        color: context.eco.textBody.withAlpha(153),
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
              fontSize: 14,
              color: context.eco.textBody,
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

Widget _buildCommentItem(CommentDetail comment, {bool showHeader = true}) {
  // If showing header (first comment in a group), show full layout
  if (showHeader) {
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
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: context.eco.textBody,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _getTimeAgo(comment.createdAt),
                      style: TextStyle(
                        fontSize: 11,
                        color: context.eco.textBody.withAlpha(153),
                      ),
                    ),
                    const Spacer(),
                    // Only show 3 dots if it's the user's own comment
                    if (comment.userId == currentUserId)
                      GestureDetector(
                        onTap: () => _showCommentOptions(context, comment),
                        child: Icon(
                          Icons.more_horiz,
                          color: context.eco.textBody.withAlpha(153),
                          size: 16,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  comment.textContent,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.eco.textBody,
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

  // Continuation comment (same user as previous) - no avatar/name, just aligned text
  return Padding(
    padding: const EdgeInsets.only(left: 60.0, right: 16.0, top: 8.0, bottom: 8.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  comment.textContent,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.eco.textBody,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _getTimeAgo(comment.createdAt),
                style: TextStyle(
                  fontSize: 11,
                  color: context.eco.textBody.withAlpha(153),
                ),
              ),
              // Own comments: delete. Others' comments: block (App Store 1.2).
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showCommentOptions(context, comment),
                child: Icon(
                  Icons.more_horiz,
                  color: context.eco.textBody.withAlpha(153),
                  size: 16,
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
            
            // Delete option (own comments only)
            if (comment.userId == currentUserId)
              ListTile(
                leading: Icon(
                  Icons.delete,
                  color: Colors.red,
                ),
                title: Text(
                  'Delete Comment',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 16,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop(); // Close bottom sheet
                  _showDeleteCommentConfirmation(context, comment);
                },
              ),

            // Block option (others' comments — App Store 1.2)
            if (comment.userId != currentUserId)
              ListTile(
                leading: const Icon(
                  Icons.block_rounded,
                  color: Colors.red,
                ),
                title: Text(
                  'Block ${comment.userName}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                subtitle: Text(
                  'Hide all their posts and comments',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 12,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _confirmBlockCommenter(comment);
                },
              ),

            const SizedBox(height: 10),
          ],
        ),
      );
    },
  );
}

/// Confirm and block a commenter; their comments vanish locally now and
/// server-side on future fetches.
Future<void> _confirmBlockCommenter(CommentDetail comment) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Block ${comment.userName}?'),
      content: const Text(
        'You won\'t see their posts or comments anymore. You can unblock them anytime from Settings → Blocked Users.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: context.eco.error,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Block'),
        ),
      ],
    ),
  );
  if (confirmed != true || !mounted) return;

  final success = await ApiService.blockUser(comment.userId);
  if (!mounted) return;
  if (success) {
    setState(() {
      comments.removeWhere((c) => c.userId == comment.userId);
    });
    AppSnackBar.success(context, '${comment.userName} has been blocked.');
  } else {
    AppSnackBar.error(context, 'Couldn\'t block right now. Please try again.');
  }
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
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to delete this comment? This action cannot be undone.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.white70),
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
    String url = '${ApiService.baseUrl}/api/feed/${widget.postId}/comments/${comment.commentId}';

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
            style: TextStyle(),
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
          style: TextStyle(),
        ),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 2),
      ),
    );
  }
}  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.eco.background,
      appBar: AppBar(
        backgroundColor: context.eco.background,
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
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: context.eco.textBody,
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
                          color: context.eco.textBody.withAlpha(153),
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

                        // Check if this is a consecutive comment from the same user
                        final currentComment = comments[index];
                        final bool showHeader = index == 0 ||
                            comments[index - 1].userId != currentComment.userId;

                        return _buildCommentItem(currentComment, showHeader: showHeader);
                      },
                      childCount: comments.length + (isLoading ? 1 : 0),
                    ),
                  ),
              ],
            ),
          ),
          _buildCommentsInput(),
        ],
      ),
    );
  }

  Widget _buildCommentsInput() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: context.eco.background,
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
          mainAxisSize: MainAxisSize.min,
          children: [
            // Moderation error message
            if (moderationError != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12.0),
                padding: const EdgeInsets.all(12.0),
                decoration: BoxDecoration(
                  color: Colors.red.withAlpha(25),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.withAlpha(77)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        moderationError!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => moderationError = null),
                      child: const Icon(Icons.close, color: Colors.red, size: 18),
                    ),
                  ],
                ),
              ),

            // Free text input field
            Builder(
              builder: (context) {
                final isDark = Theme.of(context).brightness == Brightness.dark;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _commentController,
                        maxLines: 3,
                        minLines: 1,
                        maxLength: 500,
                        enabled: !isSubmittingComment && !isCheckingModeration,
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white : context.eco.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Write a comment...',
                          hintStyle: TextStyle(
                            color: isDark
                                ? Colors.white.withAlpha(128)
                                : context.eco.textBody.withAlpha(102),
                          ),
                          filled: true,
                          fillColor: isDark ? const Color(0xFF1E3322) : context.eco.field,
                          counterText: '',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(
                              color: Colors.grey.withAlpha(51),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ),
                        onChanged: (_) {
                          if (moderationError != null) {
                            setState(() => moderationError = null);
                          }
                        },
                      ),
                    ),
                const SizedBox(width: 12),
                // Send button
                GestureDetector(
                  onTap: (isSubmittingComment || isCheckingModeration)
                      ? null
                      : _submitFreeComment,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: (isSubmittingComment || isCheckingModeration)
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                    ),
                  ),
                ),
                  ],
                );
              },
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
        color: context.eco.textBody,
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
        color: context.eco.textBody,
      ),
      onPressed: () => context.pop(),
    );
  }
}