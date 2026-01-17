import 'package:ecohealth/services/content_moderation_service.dart';
import 'package:ecohealth/widgets/create_post_page_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/services/post_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/services/api_service.dart';

class CreatePostScreen extends StatefulWidget {
  final String? communityId;
  final String? communityName;

  const CreatePostScreen({
    super.key,
    this.communityId,
    this.communityName,
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  bool _isPosting = false;
  bool _isCheckingModeration = false;
  bool isLoading = true;
  Map<String, dynamic>? userProfile;
  final _postController = TextEditingController();
  final _focusNode = FocusNode();
  String? _moderationError;
  int _charCount = 0;
  static const int _maxChars = 500;
  static const int _minChars = 10;

  // Eco-friendly prompt suggestions
  final List<String> _promptSuggestions = [
    "🌱 Share your eco win today!",
    "♻️ What sustainable choice did you make?",
    "🚲 How did you reduce your carbon footprint?",
    "🌿 Share a green tip with the community!",
    "💚 What's inspiring your eco journey?",
  ];

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    _postController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _postController.removeListener(_onTextChanged);
    _postController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {
      _charCount = _postController.text.length;
      _moderationError = null;
    });
  }

  Future<void> _loadUserProfile() async {
    try {
      setState(() => isLoading = true);

      final cachedUserData = await TokenManager.getUserData();
      if (cachedUserData != null) {
        setState(() {
          userProfile = cachedUserData;
          isLoading = false;
        });
      }

      final freshProfile = await ApiService.getUserProfile();
      if (freshProfile != null) {
        setState(() {
          userProfile = freshProfile;
          isLoading = false;
        });

        await TokenManager.saveTokens(
          accessToken: await TokenManager.getAccessToken() ?? '',
          refreshToken: await TokenManager.getRefreshToken() ?? '',
          userData: freshProfile,
        );
      } else if (cachedUserData == null) {
        setState(() => isLoading = false);
        if (mounted) {
          _showSnackBar('Failed to load profile data', isError: true);
        }
      }
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        _showSnackBar('Error loading profile', isError: true);
      }
    }
  }

  Future<void> _createPost() async {
    final content = _postController.text.trim();

    if (content.isEmpty) {
      _showSnackBar('Please write something to share', isError: true);
      return;
    }

    if (content.length < _minChars) {
      _showSnackBar('Please write at least $_minChars characters', isError: true);
      return;
    }

    // Step 1: Quick local moderation check
    final localCheck = ContentModerationService.quickLocalCheck(content);
    if (!localCheck.isAllowed) {
      setState(() => _moderationError = localCheck.reason);
      HapticFeedback.mediumImpact();
      return;
    }

    // Step 2: Show confirmation dialog
    final confirmed = await _showConfirmationDialog(content);
    if (!confirmed) return;

    setState(() {
      _isPosting = true;
      _isCheckingModeration = true;
    });

    try {
      // Step 3: Server-side moderation check
      final moderationResult = await ContentModerationService.moderateContent(content);

      if (!moderationResult.isAllowed) {
        setState(() {
          _isPosting = false;
          _isCheckingModeration = false;
          _moderationError = moderationResult.reason ??
              'Your post was flagged by our content filter. Please revise and try again.';
        });
        HapticFeedback.mediumImpact();
        return;
      }

      setState(() => _isCheckingModeration = false);

      // Step 4: Create the post
      final result = await PostService.createPost(
        textContent: content,
        media: null,
        communityId: widget.communityId,
      );

      if (result['success']) {
        final responseData = result['data'] as Map<String, dynamic>?;
        final gamificationData = responseData?['gamification'];

        HapticFeedback.lightImpact();
        _showSnackBar('Post shared successfully!');
        _postController.clear();
        // Return data to community page - animation will trigger there
        if (mounted) {
          context.pop({
            'created': true,
            'gamification': gamificationData,
          });
        }
      } else {
        _showSnackBar(result['error'] ?? 'Failed to share post', isError: true);
      }
    } catch (e) {
      _showSnackBar('An error occurred while sharing the post', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isPosting = false;
          _isCheckingModeration = false;
        });
      }
    }
  }

  Future<bool> _showConfirmationDialog(String content) async {
    return await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: context.dashboardBackground,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Share Post?',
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
                widget.communityName != null
                    ? 'Your post will be shared in ${widget.communityName}.'
                    : 'Your post will be visible to everyone in the Global Feed.',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: context.dashboardEcoTipText,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.challengeCardBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: context.trackCardBorder),
                ),
                child: Text(
                  content,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    color: context.signUpTextHeader,
                  ),
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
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
                  color: context.dashboardEcoTipText,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.signUpWithEmailButtonColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text(
                'Share',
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
        content: Text(message, style: const TextStyle(fontFamily: 'Lexend')),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
          color: context.trackCardBorder,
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
      child: profilePictureUrl != null && profilePictureUrl.isNotEmpty
          ? ClipOval(
              child: Image.network(
                profilePictureUrl,
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildDefaultAvatar(displayName);
                },
              ),
            )
          : _buildDefaultAvatar(displayName),
    );
  }

  Widget _buildDefaultAvatar(String displayName) {
    final firstLetter = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';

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

    final bool canPost = _charCount >= _minChars && _charCount <= _maxChars && !_isPosting;

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Header(),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // User Info Section
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildProfilePicture(),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              isLoading
                                  ? Container(
                                      width: 100,
                                      height: 16,
                                      decoration: BoxDecoration(
                                        color: context.trackCardBorder,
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
                                    ),
                              const SizedBox(height: 2),
                              Text(
                                widget.communityName != null
                                    ? 'Posting to ${widget.communityName}'
                                    : 'Sharing with Global Feed',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 13,
                                  color: context.dashboardEcoTipText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Text Input Area
                    Builder(
                      builder: (context) {
                        final isDark = Theme.of(context).brightness == Brightness.dark;
                        final backgroundColor =
                            isDark ? const Color(0xFF1E3322) : Colors.white;
                        return Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: backgroundColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _moderationError != null
                                  ? AppColors.postLikedColor
                                  : isDark ? const Color(0xFF3A5A40) : const Color(0xFFE0E0E0),
                              width: _moderationError != null ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              TextField(
                                controller: _postController,
                                focusNode: _focusNode,
                                maxLines: 6,
                                maxLength: _maxChars,
                                buildCounter: (
                                  context, {
                                  required int currentLength,
                                  required bool isFocused,
                                  required int? maxLength,
                                }) {
                                  return null;
                                },
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 16,
                                  color: isDark ? Colors.white : Colors.black87,
                                  height: 1.5,
                                ),
                                decoration: InputDecoration(
                                  hintText: "What's your eco story today?",
                                  hintStyle: TextStyle(
                                    fontFamily: 'Lexend',
                                    color: isDark
                                        ? Colors.white.withAlpha(128)
                                        : Colors.grey[500],
                                  ),
                                  filled: false,
                                  fillColor: Colors.transparent,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  errorBorder: InputBorder.none,
                                  focusedErrorBorder: InputBorder.none,
                                  contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                                ),
                              ),
                              // Character count inside the box
                              Padding(
                                padding: const EdgeInsets.only(right: 16, bottom: 12),
                                child: Text(
                                  '$_charCount / $_maxChars',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 12,
                                    color: _charCount > _maxChars
                                        ? AppColors.postLikedColor
                                        : _charCount >= _minChars
                                            ? context.signUpWithEmailButtonColor
                                            : isDark ? Colors.white.withAlpha(128) : Colors.grey[500],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    // Moderation error message
                    if (_moderationError != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.postLikedColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.postLikedColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: AppColors.postLikedColor,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _moderationError!,
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 13,
                                  color: AppColors.postLikedColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    // Prompt Suggestions (non-interactive inspiration)
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          size: 16,
                          color: context.dashboardEcoTipText.withValues(alpha: 0.7),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Ideas to inspire you',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: context.dashboardEcoTipText.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.dashboardEcoTipText.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: context.dashboardEcoTipText.withValues(alpha: 0.1),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _promptSuggestions.map((prompt) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(
                              prompt,
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 13,
                                color: context.dashboardEcoTipText.withValues(alpha: 0.75),
                                height: 1.4,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Community Guidelines reminder (subtle inline)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.eco,
                          color: context.signUpWithEmailButtonColor.withValues(alpha: 0.6),
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Keep it positive and eco-friendly',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 11,
                            color: context.dashboardEcoTipText.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Post Button
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: context.dashboardBackground,
              child: ElevatedButton(
                onPressed: canPost ? _createPost : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: canPost
                      ? context.signUpWithEmailButtonColor
                      : context.trackCardBorder,
                  foregroundColor: Colors.white,
                  disabledForegroundColor: context.dashboardEcoTipText,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  elevation: 0,
                ),
                child: _isPosting
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _isCheckingModeration ? 'Checking...' : 'Posting...',
                            style: const TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        _charCount < _minChars
                            ? 'Write at least $_minChars characters'
                            : 'Share Post',
                        style: const TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
