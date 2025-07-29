// widgets/user_display_widget.dart
import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/token_manager.dart';

class UserDisplayWidget extends StatefulWidget {
  final double? avatarSize;
  final double? nameSize;
  final String? subtitle;
  final bool showSubtitle;
  final MainAxisAlignment? alignment;
  final bool showLoadingPlaceholder;
  final VoidCallback? onTap;

  const UserDisplayWidget({
    super.key,
    this.avatarSize = 48,
    this.nameSize = 16,
    this.subtitle,
    this.showSubtitle = false,
    this.alignment = MainAxisAlignment.start,
    this.showLoadingPlaceholder = true,
    this.onTap,
  });

  @override
  State<UserDisplayWidget> createState() => _UserDisplayWidgetState();
}

class _UserDisplayWidgetState extends State<UserDisplayWidget> {
  Map<String, dynamic>? userData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final data = await TokenManager.getUserData();
      setState(() {
        userData = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      print('Error loading user data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading && widget.showLoadingPlaceholder) {
      return _buildLoadingPlaceholder(context);
    }

    // Extract user information
    final displayName = userData?['displayName'] ?? 
                       userData?['name'] ?? 
                       userData?['email']?.split('@')[0] ?? 
                       'User';
    final profilePicture = userData?['photoURL'] ?? userData?['profilePicture'];
    final email = userData?['email'];

    return GestureDetector(
      onTap: widget.onTap,
      child: Row(
        mainAxisAlignment: widget.alignment!,
        children: [
          // Profile Picture
          UserAvatar(
            profilePicture: profilePicture,
            displayName: displayName,
            size: widget.avatarSize!,
          ),
          const SizedBox(width: 12),
          // User Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  displayName,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: widget.nameSize,
                    fontWeight: FontWeight.w600,
                    color: context.signUpTextHeader,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (widget.showSubtitle) ...[
                  const SizedBox(height: 2),
                  Text(
                    widget.subtitle ?? email ?? '',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: (widget.nameSize! * 0.8),
                      color: context.signUpTextHeader.withOpacity(0.6),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingPlaceholder(BuildContext context) {
    return Row(
      mainAxisAlignment: widget.alignment!,
      children: [
        // Loading placeholder for profile picture
        Container(
          width: widget.avatarSize,
          height: widget.avatarSize,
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
        ),
        const SizedBox(width: 12),
        // Loading placeholder for name
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 120,
                height: widget.nameSize,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              if (widget.showSubtitle) ...[
                const SizedBox(height: 4),
                Container(
                  width: 80,
                  height: widget.nameSize! * 0.8,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// Separate Avatar Component for even more reusability
class UserAvatar extends StatelessWidget {
  final String? profilePicture;
  final String displayName;
  final double size;
  final VoidCallback? onTap;

  const UserAvatar({
    super.key,
    this.profilePicture,
    required this.displayName,
    this.size = 48,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: context.signUpTextHeader.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: profilePicture != null && profilePicture!.isNotEmpty
            ? ClipOval(
                child: Image.network(
                  profilePicture!,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return _buildDefaultAvatar();
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.grey[200],
                      ),
                      child: Center(
                        child: SizedBox(
                          width: size * 0.4,
                          height: size * 0.4,
                          child: const CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  },
                ),
              )
            : _buildDefaultAvatar(),
      ),
    );
  }

  Widget _buildDefaultAvatar() {
    final firstLetter = displayName.isNotEmpty 
        ? displayName[0].toUpperCase() 
        : 'U';
    
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            _getAvatarColor(displayName),
            _getAvatarColor(displayName).withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          firstLetter,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.4,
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
}

// Usage Examples Widget (for demonstration)
class UserWidgetExamples extends StatelessWidget {
  const UserWidgetExamples({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('User Widget Examples')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Large Profile Display:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const UserDisplayWidget(
              avatarSize: 60,
              nameSize: 20,
              showSubtitle: true,
              subtitle: 'View Profile',
            ),
            
            const SizedBox(height: 32),
            const Text('Small Header Display:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const UserDisplayWidget(
              avatarSize: 32,
              nameSize: 14,
            ),
            
            const SizedBox(height: 32),
            const Text('Post Creation Style:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const UserDisplayWidget(
              avatarSize: 48,
              nameSize: 16,
              showSubtitle: true,
              subtitle: 'What\'s on your mind?',
            ),
            
            const SizedBox(height: 32),
            const Text('Just Avatar:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                UserAvatar(displayName: 'John Doe', size: 40),
                const SizedBox(width: 16),
                UserAvatar(displayName: 'Jane Smith', size: 60),
                const SizedBox(width: 16),
                UserAvatar(displayName: 'Mike Johnson', size: 80),
              ],
            ),
          ],
        ),
      ),
    );
  }
}