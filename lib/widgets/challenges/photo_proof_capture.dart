import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ecohealth/core/theme/app_theme.dart';

/// Widget for capturing and previewing photo proof for challenge verification
class PhotoProofCapture extends StatefulWidget {
  /// Callback when photo is captured/selected
  final ValueChanged<File> onPhotoSelected;

  /// Callback when photo is submitted
  final Future<void> Function(File photo, String? note)? onSubmit;

  /// Optional hint text for what kind of photo is needed
  final String? hintText;

  /// Whether submission is in progress
  final bool isSubmitting;

  /// Challenge type for context
  final String? challengeType;

  const PhotoProofCapture({
    super.key,
    required this.onPhotoSelected,
    this.onSubmit,
    this.hintText,
    this.isSubmitting = false,
    this.challengeType,
  });

  @override
  State<PhotoProofCapture> createState() => _PhotoProofCaptureState();
}

class _PhotoProofCaptureState extends State<PhotoProofCapture>
    with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  final TextEditingController _noteController = TextEditingController();
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
        widget.onPhotoSelected(_selectedImage!);
        _animController.forward(from: 0);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showSourcePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _SourcePickerSheet(
        onCameraTap: () {
          Navigator.pop(context);
          _pickImage(ImageSource.camera);
        },
        onGalleryTap: () {
          Navigator.pop(context);
          _pickImage(ImageSource.gallery);
        },
      ),
    );
  }

  void _clearImage() {
    setState(() {
      _selectedImage = null;
    });
  }

  Future<void> _submit() async {
    if (_selectedImage != null && widget.onSubmit != null) {
      await widget.onSubmit!(_selectedImage!, _noteController.text.trim());
    }
  }

  String _getHintForType() {
    if (widget.hintText != null) return widget.hintText!;

    switch (widget.challengeType?.toLowerCase()) {
      case 'diet':
        return 'Take a photo of your plant-based meal';
      case 'lifestyle':
        return 'Capture your eco-friendly activity';
      default:
        return 'Take a photo as proof of completion';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Photo capture/preview area
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          height: _selectedImage != null ? 280 : 180,
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withOpacity(0.05)
                : Colors.black.withOpacity(0.03),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _selectedImage != null
                  ? context.startButtonChallengesPage.withOpacity(0.5)
                  : (isDark ? Colors.white24 : Colors.black12),
              width: 2,
              strokeAlign: BorderSide.strokeAlignInside,
            ),
          ),
          child: _selectedImage != null
              ? _buildImagePreview(isDark)
              : _buildCapturePrompt(isDark),
        ),

        // Note input (shown when image selected)
        if (_selectedImage != null) ...[
          const SizedBox(height: 16),
          _buildNoteInput(isDark),
        ],

        // Submit button
        if (_selectedImage != null && widget.onSubmit != null) ...[
          const SizedBox(height: 16),
          _buildSubmitButton(isDark),
        ],
      ],
    );
  }

  Widget _buildCapturePrompt(bool isDark) {
    return InkWell(
      onTap: _showSourcePicker,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.startButtonChallengesPage.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.camera_alt_rounded,
              size: 40,
              color: context.startButtonChallengesPage,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Tap to add photo proof',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: context.signUpTextHeader,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _getHintForType(),
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 13,
                color: context.dashboardEcoTipText,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview(bool isDark) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Image
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.file(
              _selectedImage!,
              fit: BoxFit.cover,
            ),
          ),

          // Gradient overlay at top
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 60,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.5),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Action buttons
          Positioned(
            top: 8,
            right: 8,
            child: Row(
              children: [
                // Change photo
                _ActionButton(
                  icon: Icons.refresh_rounded,
                  onTap: _showSourcePicker,
                  tooltip: 'Change photo',
                ),
                const SizedBox(width: 8),
                // Remove photo
                _ActionButton(
                  icon: Icons.close_rounded,
                  onTap: _clearImage,
                  tooltip: 'Remove photo',
                  isDestructive: true,
                ),
              ],
            ),
          ),

          // Verified badge (placeholder)
          Positioned(
            bottom: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.photo_camera_rounded,
                    size: 16,
                    color: Colors.white.withOpacity(0.9),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Photo ready',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteInput(bool isDark) {
    return TextField(
      controller: _noteController,
      maxLines: 2,
      maxLength: 200,
      style: TextStyle(
        fontFamily: 'Lexend',
        fontSize: 14,
        color: context.signUpTextHeader,
      ),
      decoration: InputDecoration(
        hintText: 'Add a note (optional)...',
        hintStyle: TextStyle(
          fontFamily: 'Lexend',
          color: context.dashboardEcoTipText,
        ),
        filled: true,
        fillColor: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.black.withOpacity(0.03),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.all(16),
        counterStyle: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 11,
          color: context.dashboardEcoTipText,
        ),
      ),
    );
  }

  Widget _buildSubmitButton(bool isDark) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 56,
      child: ElevatedButton(
        onPressed: widget.isSubmitting ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: context.startButtonChallengesPage,
          foregroundColor: Colors.white,
          disabledBackgroundColor:
              context.startButtonChallengesPage.withOpacity(0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: widget.isSubmitting
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_rounded, size: 22),
                  const SizedBox(width: 10),
                  const Text(
                    'Submit for Verification',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final bool isDestructive;

  const _ActionButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withOpacity(0.4),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(
              icon,
              size: 20,
              color: isDestructive ? Colors.red[300] : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _SourcePickerSheet extends StatelessWidget {
  final VoidCallback onCameraTap;
  final VoidCallback onGalleryTap;

  const _SourcePickerSheet({
    required this.onCameraTap,
    required this.onGalleryTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            Text(
              'Add Photo Proof',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose how you want to add your photo',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.dashboardEcoTipText,
              ),
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: _SourceOption(
                    icon: Icons.camera_alt_rounded,
                    label: 'Camera',
                    onTap: onCameraTap,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _SourceOption(
                    icon: Icons.photo_library_rounded,
                    label: 'Gallery',
                    onTap: onGalleryTap,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SourceOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withOpacity(0.05)
              : Colors.black.withOpacity(0.03),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? Colors.white12 : Colors.black12,
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.startButtonChallengesPage.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 32,
                color: context.startButtonChallengesPage,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: context.signUpTextHeader,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Verification status display widget
class VerificationStatusBadge extends StatelessWidget {
  final String status;
  final double? confidence;

  const VerificationStatusBadge({
    super.key,
    required this.status,
    this.confidence,
  });

  @override
  Widget build(BuildContext context) {
    final config = _getStatusConfig();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: config.color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: config.color.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            config.icon,
            size: 16,
            color: config.color,
          ),
          const SizedBox(width: 6),
          Text(
            config.label,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: config.color,
            ),
          ),
          if (confidence != null) ...[
            const SizedBox(width: 4),
            Text(
              '(${(confidence! * 100).toInt()}%)',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 11,
                color: config.color.withOpacity(0.8),
              ),
            ),
          ],
        ],
      ),
    );
  }

  _StatusConfig _getStatusConfig() {
    switch (status.toLowerCase()) {
      case 'approved':
        return _StatusConfig(
          icon: Icons.check_circle_rounded,
          label: 'Verified',
          color: const Color(0xFF4CAF50),
        );
      case 'pending':
        return _StatusConfig(
          icon: Icons.hourglass_top_rounded,
          label: 'Pending',
          color: const Color(0xFFFF9800),
        );
      case 'rejected':
        return _StatusConfig(
          icon: Icons.cancel_rounded,
          label: 'Rejected',
          color: const Color(0xFFF44336),
        );
      default:
        return _StatusConfig(
          icon: Icons.help_outline_rounded,
          label: 'Unknown',
          color: Colors.grey,
        );
    }
  }
}

class _StatusConfig {
  final IconData icon;
  final String label;
  final Color color;

  _StatusConfig({
    required this.icon,
    required this.label,
    required this.color,
  });
}
