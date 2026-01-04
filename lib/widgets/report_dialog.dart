import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/content_moderation_service.dart';
import 'package:flutter/material.dart';

/// Callback when a report is submitted
/// [postRemoved] indicates if the post was auto-removed due to report threshold
typedef ReportSubmittedCallback = void Function({bool postRemoved});

/// A bottom sheet dialog for reporting posts or comments
class ReportDialog extends StatefulWidget {
  final String postId;
  final String? commentId;
  final ReportSubmittedCallback? onReportSubmitted;

  const ReportDialog({
    super.key,
    required this.postId,
    this.commentId,
    this.onReportSubmitted,
  });

  /// Show the report dialog as a bottom sheet
  static Future<void> show({
    required BuildContext context,
    required String postId,
    String? commentId,
    ReportSubmittedCallback? onReportSubmitted,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ReportDialog(
        postId: postId,
        commentId: commentId,
        onReportSubmitted: onReportSubmitted,
      ),
    );
  }

  @override
  State<ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<ReportDialog> {
  ReportReason? _selectedReason;
  final _detailsController = TextEditingController();
  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    if (_selectedReason == null) {
      setState(() => _error = 'Please select a reason');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    final result = widget.commentId != null
        ? await ContentModerationService.reportComment(
            postId: widget.postId,
            commentId: widget.commentId!,
            reason: _selectedReason!,
            additionalDetails: _detailsController.text.trim().isNotEmpty
                ? _detailsController.text.trim()
                : null,
          )
        : await ContentModerationService.reportPost(
            postId: widget.postId,
            reason: _selectedReason!,
            additionalDetails: _detailsController.text.trim().isNotEmpty
                ? _detailsController.text.trim()
                : null,
          );

    if (!mounted) return;

    setState(() => _isSubmitting = false);

    if (result.success) {
      Navigator.of(context).pop();
      widget.onReportSubmitted?.call(postRemoved: result.postRemoved);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                result.postRemoved ? Icons.delete_sweep : Icons.check_circle,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  result.message ?? 'Report submitted',
                  style: const TextStyle(fontFamily: 'Lexend'),
                ),
              ),
            ],
          ),
          backgroundColor: result.postRemoved ? Colors.orange : Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: result.postRemoved ? const Duration(seconds: 5) : const Duration(seconds: 3),
        ),
      );
    } else {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: EdgeInsets.only(bottom: bottomPadding),
      decoration: BoxDecoration(
        color: context.dashboardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.postButtonsColors,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Title
              Row(
                children: [
                  Icon(
                    Icons.flag_outlined,
                    color: AppColors.postLikedColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    widget.commentId != null ? 'Report Comment' : 'Report Post',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: context.signUpTextHeader,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Help us understand what\'s wrong with this content.',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  color: context.dashboardEcoTipText,
                ),
              ),
              const SizedBox(height: 24),

              // Reason selection
              Text(
                'Why are you reporting this?',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.signUpTextHeader,
                ),
              ),
              const SizedBox(height: 12),

              // Reason chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ReportReason.values.map((reason) {
                  final isSelected = _selectedReason == reason;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedReason = reason),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.postLikedColor.withValues(alpha: 0.15)
                            : context.challengeCardBackground,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.postLikedColor
                              : context.trackCardBorder,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Text(
                        reason.displayName,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 14,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          color: isSelected
                              ? AppColors.postLikedColor
                              : context.signUpTextHeader,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Additional details
              Text(
                'Additional details (optional)',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  color: context.dashboardEcoTipText,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _detailsController,
                maxLines: 3,
                maxLength: 500,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  color: context.signUpTextHeader,
                ),
                decoration: InputDecoration(
                  hintText: 'Tell us more about why you\'re reporting this...',
                  hintStyle: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.dashboardEcoTipText.withValues(alpha: 0.6),
                  ),
                  filled: true,
                  fillColor: context.challengeCardBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.trackCardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.trackCardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: context.signUpWithEmailButtonColor,
                      width: 2,
                    ),
                  ),
                  counterStyle: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.dashboardEcoTipText,
                  ),
                ),
              ),

              // Error message
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.postLikedColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.postLikedColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: AppColors.postLikedColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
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
              const SizedBox(height: 24),

              // Submit button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.postLikedColor,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.postLikedColor.withValues(alpha: 0.5),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Submit Report',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),

              // Cancel button
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      color: context.dashboardEcoTipText,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
