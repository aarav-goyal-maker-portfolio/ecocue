import 'dart:io';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/feedback_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

class HelpFeedbackScreen extends StatefulWidget {
  const HelpFeedbackScreen({super.key});

  @override
  State<HelpFeedbackScreen> createState() => _HelpFeedbackScreenState();
}

class _HelpFeedbackScreenState extends State<HelpFeedbackScreen>
    with TickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _feedbackController = TextEditingController();
  File? _selectedImage;
  bool _isSubmitting = false;
  bool _isLoadingFAQs = true;
  List<Map<String, dynamic>> _faqs = [];
  int? _expandedFAQIndex;

  late final AnimationController _entryController;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _loadFAQs();
  }

  @override
  void dispose() {
    _entryController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _loadFAQs() async {
    final result = await FeedbackService.getFAQs();
    if (mounted) {
      setState(() {
        _isLoadingFAQs = false;
        if (result['success'] == true) {
          _faqs = List<Map<String, dynamic>>.from(result['faqs'] ?? []);
        }
      });
    }
  }

  Future<void> _pickImage() async {
    HapticFeedback.lightImpact();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
                  'Add Screenshot',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 24),
                _buildPickerOption(
                  icon: Icons.photo_library_outlined,
                  label: 'Choose from Gallery',
                  onTap: () async {
                    Navigator.pop(context);
                    final XFile? image = await _picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1920,
                      maxHeight: 1080,
                      imageQuality: 85,
                    );
                    if (image != null) {
                      setState(() {
                        _selectedImage = File(image.path);
                      });
                    }
                  },
                  isDark: isDark,
                ),
                const SizedBox(height: 12),
                _buildPickerOption(
                  icon: Icons.camera_alt_outlined,
                  label: 'Take a Photo',
                  onTap: () async {
                    Navigator.pop(context);
                    final XFile? image = await _picker.pickImage(
                      source: ImageSource.camera,
                      maxWidth: 1920,
                      maxHeight: 1080,
                      imageQuality: 85,
                    );
                    if (image != null) {
                      setState(() {
                        _selectedImage = File(image.path);
                      });
                    }
                  },
                  isDark: isDark,
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPickerOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    final accentGreen = isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withAlpha(8) : Colors.black.withAlpha(5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(8),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accentGreen.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accentGreen, size: 22),
            ),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitFeedback() async {
    if (_feedbackController.text.trim().isEmpty) {
      _showSnackBar('Please enter your feedback', isError: true);
      return;
    }

    HapticFeedback.mediumImpact();

    setState(() {
      _isSubmitting = true;
    });

    final result = await FeedbackService.submitFeedback(
      feedback: _feedbackController.text.trim(),
      screenshot: _selectedImage,
      platform: Platform.isIOS ? 'ios' : 'android',
    );

    if (mounted) {
      setState(() {
        _isSubmitting = false;
      });

      if (result['success'] == true) {
        _showSnackBar(result['message'] ?? 'Thank you for your feedback!');
        _feedbackController.clear();
        setState(() {
          _selectedImage = null;
        });
      } else {
        _showSnackBar(result['error'] ?? 'Failed to submit feedback', isError: true);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentGreen = isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'Lexend')),
        backgroundColor: isError ? Colors.red.shade600 : accentGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: Duration(seconds: isError ? 3 : 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final bgColor = isDark ? const Color(0xFF000000) : const Color(0xFFF8F8F8);
    final accentGreen = isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final subtitleColor = isDark ? Colors.white60 : const Color(0xFF666666);
    final cardColor = isDark ? const Color(0xFF1A1A1A) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      body: AnimatedBuilder(
        animation: _entryController,
        builder: (context, _) {
          final entryT = Curves.easeOut.transform(_entryController.value);

          return SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    children: [
                      _BackButton(
                        textColor: textColor,
                        isDark: isDark,
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          context.pop();
                        },
                      ),
                      const Spacer(),
                      Text(
                        'Help & Feedback',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 44),
                    ],
                  ),
                ),

                // Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),

                        // FAQs Section
                        Transform.translate(
                          offset: Offset(0, 20 * (1 - entryT)),
                          child: Opacity(
                            opacity: entryT,
                            child: _buildSectionHeader(
                              icon: Icons.help_outline_rounded,
                              title: 'Frequently Asked Questions',
                              accentGreen: accentGreen,
                              textColor: textColor,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // FAQ List
                        Transform.translate(
                          offset: Offset(0, 30 * (1 - entryT)),
                          child: Opacity(
                            opacity: entryT,
                            child: _isLoadingFAQs
                                ? _buildFAQsLoading(cardColor, isDark)
                                : _buildFAQsList(cardColor, textColor, subtitleColor, accentGreen, isDark),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Feedback Section
                        Transform.translate(
                          offset: Offset(0, 20 * (1 - entryT)),
                          child: Opacity(
                            opacity: entryT,
                            child: _buildSectionHeader(
                              icon: Icons.rate_review_outlined,
                              title: 'Share Your Feedback',
                              accentGreen: accentGreen,
                              textColor: textColor,
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        Transform.translate(
                          offset: Offset(0, 20 * (1 - entryT)),
                          child: Opacity(
                            opacity: entryT,
                            child: Text(
                              'Help us improve EcoCue with your suggestions',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 14,
                                color: subtitleColor,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Feedback Text Input (matching community post style)
                        Transform.translate(
                          offset: Offset(0, 30 * (1 - entryT)),
                          child: Opacity(
                            opacity: entryT,
                            child: Container(
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF1E3322)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFF3A5A40)
                                      : const Color(0xFFE0E0E0),
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  TextField(
                                    controller: _feedbackController,
                                    maxLines: 6,
                                    maxLength: 2000,
                                    onChanged: (_) => setState(() {}),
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
                                      hintText: 'Tell us what you think, report a bug, or suggest a feature...',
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
                                      contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                                    ),
                                  ),
                                  // Character count inside the box
                                  Padding(
                                    padding: const EdgeInsets.only(right: 16, bottom: 12),
                                    child: Text(
                                      '${_feedbackController.text.length} / 2000',
                                      style: TextStyle(
                                        fontFamily: 'Lexend',
                                        fontSize: 12,
                                        color: _feedbackController.text.length > 2000
                                            ? Colors.red
                                            : _feedbackController.text.isNotEmpty
                                                ? accentGreen
                                                : (isDark ? Colors.white.withAlpha(128) : Colors.grey[500]),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Screenshot Section (separate from text input)
                        Transform.translate(
                          offset: Offset(0, 30 * (1 - entryT)),
                          child: Opacity(
                            opacity: entryT,
                            child: Row(
                              children: [
                                // Attach button
                                GestureDetector(
                                  onTap: _pickImage,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF1E3322)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isDark
                                            ? const Color(0xFF3A5A40)
                                            : const Color(0xFFE0E0E0),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.add_photo_alternate_outlined,
                                          size: 20,
                                          color: accentGreen,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _selectedImage != null
                                              ? 'Change Screenshot'
                                              : 'Add Screenshot',
                                          style: TextStyle(
                                            fontFamily: 'Lexend',
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: textColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Selected image preview (separate)
                        if (_selectedImage != null) ...[
                          const SizedBox(height: 12),
                          Transform.translate(
                            offset: Offset(0, 30 * (1 - entryT)),
                            child: Opacity(
                              opacity: entryT,
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.file(
                                      _selectedImage!,
                                      width: 120,
                                      height: 90,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: 6,
                                    right: 6,
                                    child: GestureDetector(
                                      onTap: () {
                                        HapticFeedback.lightImpact();
                                        setState(() {
                                          _selectedImage = null;
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withAlpha(150),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 20),

                        // Submit Button
                        Transform.translate(
                          offset: Offset(0, 30 * (1 - entryT)),
                          child: Opacity(
                            opacity: entryT,
                            child: _SubmitButton(
                              label: 'Submit Feedback',
                              isLoading: _isSubmitting,
                              loadingLabel: 'Submitting...',
                              accentGreen: accentGreen,
                              isDark: isDark,
                              onPressed: _submitFeedback,
                            ),
                          ),
                        ),

                        SizedBox(height: size.height * 0.05),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required Color accentGreen,
    required Color textColor,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: accentGreen.withAlpha(20),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: accentGreen),
        ),
        const SizedBox(width: 14),
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }

  Widget _buildFAQsLoading(Color cardColor, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(8),
        ),
      ),
      child: Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(
            isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50),
          ),
        ),
      ),
    );
  }

  Widget _buildFAQsList(
    Color cardColor,
    Color textColor,
    Color subtitleColor,
    Color accentGreen,
    bool isDark,
  ) {
    if (_faqs.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(8),
          ),
        ),
        child: Center(
          child: Text(
            'No FAQs available',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: subtitleColor,
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(8),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withAlpha(10),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: List.generate(_faqs.length, (index) {
            final faq = _faqs[index];
            final isExpanded = _expandedFAQIndex == index;
            final isLast = index == _faqs.length - 1;

            return Column(
              children: [
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() {
                      _expandedFAQIndex = isExpanded ? null : index;
                    });
                  },
                  child: Container(
                    color: Colors.transparent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            faq['question'] ?? '',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: textColor,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        AnimatedRotation(
                          turns: isExpanded ? 0.5 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: accentGreen,
                            size: 24,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.only(
                      left: 20,
                      right: 20,
                      bottom: 16,
                    ),
                    child: Text(
                      faq['answer'] ?? '',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 14,
                        color: subtitleColor,
                        height: 1.6,
                      ),
                    ),
                  ),
                  crossFadeState: isExpanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 200),
                ),
                if (!isLast)
                  Container(
                    height: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    color: isDark
                        ? Colors.white.withAlpha(10)
                        : Colors.black.withAlpha(5),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final Color textColor;
  final bool isDark;
  final VoidCallback onPressed;

  const _BackButton({
    required this.textColor,
    required this.isDark,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withAlpha(10) : Colors.black.withAlpha(5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(8),
          ),
        ),
        child: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 18,
          color: textColor,
        ),
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  final String label;
  final String loadingLabel;
  final bool isLoading;
  final Color accentGreen;
  final bool isDark;
  final VoidCallback onPressed;

  const _SubmitButton({
    required this.label,
    required this.loadingLabel,
    required this.isLoading,
    required this.accentGreen,
    required this.isDark,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              isLoading ? accentGreen.withAlpha(100) : accentGreen,
              isLoading ? accentGreen.withAlpha(80) : accentGreen.withAlpha(220),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: isLoading
              ? null
              : [
                  BoxShadow(
                    color: accentGreen.withAlpha(50),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: isLoading
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isDark ? Colors.black : Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    loadingLabel,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ],
              )
            : Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.black : Colors.white,
                  ),
                ),
              ),
      ),
    );
  }
}
