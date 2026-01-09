import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/models/challenge_models.dart';
import 'package:ecohealth/widgets/challenges/photo_proof_capture.dart';

/// Verification types for challenges
enum VerificationType {
  selfAttestation,
  photoProof,
  dailyLog,
}

/// Animated check-in button with success state
class CheckInButton extends StatefulWidget {
  final String challengeId;
  final bool canCheckIn;
  final VoidCallback? onSuccess;
  final VoidCallback? onChallengeCompleted;

  const CheckInButton({
    super.key,
    required this.challengeId,
    required this.canCheckIn,
    this.onSuccess,
    this.onChallengeCompleted,
  });

  @override
  State<CheckInButton> createState() => _CheckInButtonState();
}

class _CheckInButtonState extends State<CheckInButton>
    with SingleTickerProviderStateMixin {
  bool _isLoading = false;
  bool _isSuccess = false;
  String? _error;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.95), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.08), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleCheckIn() async {
    if (_isLoading || !widget.canCheckIn || _isSuccess) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final provider = context.read<ChallengeProvider>();
      final result = await provider.checkIn(widget.challengeId);

      if (!mounted) return;

      if (result?.success == true) {
        setState(() => _isSuccess = true);
        _controller.forward();

        // Update EcoPoints if gamification data present
        if (result?.gamification != null) {
          context.read<EcoPointsProvider>().updateFromApiResponse({
            'gamification': result!.gamification,
          });
        }

        widget.onSuccess?.call();

        // Check if challenge was completed
        if (result?.challengeCompleted == true) {
          widget.onChallengeCompleted?.call();
        }
      } else {
        setState(() {
          _error = result?.error ?? 'Failed to check in';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: _buildButton(context),
            );
          },
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: const TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              color: Colors.red,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  Widget _buildButton(BuildContext context) {
    final isDisabled = !widget.canCheckIn && !_isSuccess;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isDisabled ? null : _handleCheckIn,
        style: ElevatedButton.styleFrom(
          backgroundColor: _isSuccess
              ? const Color(0xFF4CAF50)
              : context.startButtonChallengesPage,
          foregroundColor: Colors.white,
          disabledBackgroundColor: context.dashboardEcoTipText.withOpacity(0.2),
          disabledForegroundColor: context.dashboardEcoTipText,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: _isSuccess ? 0 : 2,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isLoading)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            else
              Icon(
                _isSuccess
                    ? Icons.check_circle
                    : isDisabled
                        ? Icons.block
                        : Icons.touch_app,
                size: 22,
              ),
            const SizedBox(width: 10),
            Text(
              _isSuccess
                  ? 'Checked In!'
                  : isDisabled
                      ? 'Already Checked In'
                      : 'Check In Today',
              style: const TextStyle(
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

/// Inline check-in button for timeline
class InlineCheckInButton extends StatefulWidget {
  final String challengeId;
  final VoidCallback? onSuccess;

  const InlineCheckInButton({
    super.key,
    required this.challengeId,
    this.onSuccess,
  });

  @override
  State<InlineCheckInButton> createState() => _InlineCheckInButtonState();
}

class _InlineCheckInButtonState extends State<InlineCheckInButton> {
  bool _isLoading = false;

  Future<void> _handleCheckIn() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final provider = context.read<ChallengeProvider>();
      final result = await provider.checkIn(widget.challengeId);

      if (!mounted) return;

      if (result?.success == true) {
        if (result?.gamification != null) {
          context.read<EcoPointsProvider>().updateFromApiResponse({
            'gamification': result!.gamification,
          });
        }
        widget.onSuccess?.call();
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleCheckIn,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: context.startButtonChallengesPage,
          borderRadius: BorderRadius.circular(20),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.touch_app, size: 14, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'Tap to check in',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Verification-aware check-in button that handles different verification types
class VerificationCheckInButton extends StatefulWidget {
  final String challengeId;
  final bool canCheckIn;
  final VerificationType verificationType;
  final String? challengeType;
  final int? currentStreak;
  final double? streakMultiplier;
  final VoidCallback? onSuccess;
  final VoidCallback? onChallengeCompleted;
  final VoidCallback? onNavigateToDailyLog;

  const VerificationCheckInButton({
    super.key,
    required this.challengeId,
    required this.canCheckIn,
    required this.verificationType,
    this.challengeType,
    this.currentStreak,
    this.streakMultiplier,
    this.onSuccess,
    this.onChallengeCompleted,
    this.onNavigateToDailyLog,
  });

  @override
  State<VerificationCheckInButton> createState() =>
      _VerificationCheckInButtonState();
}

class _VerificationCheckInButtonState extends State<VerificationCheckInButton>
    with SingleTickerProviderStateMixin {
  bool _isLoading = false;
  bool _isSuccess = false;
  String? _error;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.95), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.08), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleButtonTap() {
    if (_isLoading || !widget.canCheckIn || _isSuccess) return;

    switch (widget.verificationType) {
      case VerificationType.selfAttestation:
        _showSelfAttestationDialog();
        break;
      case VerificationType.photoProof:
        _showPhotoProofSheet();
        break;
      case VerificationType.dailyLog:
        _handleDailyLogCheckIn();
        break;
    }
  }

  void _showSelfAttestationDialog() {
    showDialog(
      context: context,
      builder: (context) => _SelfAttestationDialog(
        currentStreak: widget.currentStreak,
        streakMultiplier: widget.streakMultiplier,
        onConfirm: () {
          Navigator.pop(context);
          _performSelfAttestCheckIn();
        },
      ),
    );
  }

  void _showPhotoProofSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _PhotoProofSheet(
        challengeType: widget.challengeType,
        onSubmit: _performPhotoCheckIn,
      ),
    );
  }

  void _handleDailyLogCheckIn() {
    // For daily log verification, check if log exists or navigate to daily log
    showDialog(
      context: context,
      builder: (context) => _DailyLogCheckDialog(
        onNavigateToLog: () {
          Navigator.pop(context);
          widget.onNavigateToDailyLog?.call();
        },
        onCheckIn: () {
          Navigator.pop(context);
          _performStandardCheckIn();
        },
      ),
    );
  }

  Future<void> _performSelfAttestCheckIn() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final provider = context.read<ChallengeProvider>();
      final result = await provider.checkIn(widget.challengeId);

      if (!mounted) return;

      if (result?.success == true) {
        setState(() => _isSuccess = true);
        _controller.forward();

        if (result?.gamification != null) {
          context.read<EcoPointsProvider>().updateFromApiResponse({
            'gamification': result!.gamification,
          });
        }

        widget.onSuccess?.call();

        if (result?.challengeCompleted == true) {
          widget.onChallengeCompleted?.call();
        }
      } else {
        setState(() {
          _error = result?.error ?? 'Failed to check in';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _performPhotoCheckIn(File photo, String? note) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final provider = context.read<ChallengeProvider>();
      // Use photo verification endpoint
      final result = await provider.checkInWithPhoto(
        widget.challengeId,
        photo,
        note: note,
      );

      if (!mounted) return;

      if (result?.success == true) {
        setState(() => _isSuccess = true);
        _controller.forward();

        if (result?.gamification != null) {
          context.read<EcoPointsProvider>().updateFromApiResponse({
            'gamification': result!.gamification,
          });
        }

        widget.onSuccess?.call();

        if (result?.challengeCompleted == true) {
          widget.onChallengeCompleted?.call();
        }

        // Close the photo sheet first
        if (mounted) {
          Navigator.pop(context);
        }

        // Show approval dialog with confidence
        if (mounted) {
          _showPhotoApprovalDialog(result?.confidence ?? 0.0);
        }
      } else {
        // Close the photo sheet first
        if (mounted) {
          Navigator.pop(context);
        }

        // Show error dialog with the rejection reason
        if (mounted) {
          _showPhotoRejectionDialog(result?.error ?? 'Photo verification failed');
        }
      }
    } catch (e) {
      // Close the photo sheet on error
      if (mounted) {
        Navigator.pop(context);
        _showPhotoRejectionDialog(e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showPhotoRejectionDialog(String errorMessage) {
    showDialog(
      context: context,
      builder: (context) => _PhotoRejectionDialog(
        errorMessage: errorMessage,
        onRetry: () {
          Navigator.pop(context);
          _showPhotoProofSheet();
        },
      ),
    );
  }

  void _showPhotoApprovalDialog(double confidence) {
    showDialog(
      context: context,
      builder: (context) => _PhotoApprovalDialog(
        confidence: confidence,
        onDismiss: () => Navigator.pop(context),
      ),
    );
  }

  Future<void> _performStandardCheckIn() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final provider = context.read<ChallengeProvider>();
      final result = await provider.checkIn(widget.challengeId);

      if (!mounted) return;

      if (result?.success == true) {
        setState(() => _isSuccess = true);
        _controller.forward();

        if (result?.gamification != null) {
          context.read<EcoPointsProvider>().updateFromApiResponse({
            'gamification': result!.gamification,
          });
        }

        widget.onSuccess?.call();

        if (result?.challengeCompleted == true) {
          widget.onChallengeCompleted?.call();
        }
      } else {
        setState(() {
          _error = result?.error ?? 'Failed to check in';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Streak bonus indicator
        if (widget.verificationType == VerificationType.selfAttestation &&
            widget.currentStreak != null &&
            widget.currentStreak! > 0) ...[
          _StreakBonusIndicator(
            streak: widget.currentStreak!,
            multiplier: widget.streakMultiplier ?? 1.0,
          ),
          const SizedBox(height: 12),
        ],

        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: _buildButton(context),
            );
          },
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: const TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              color: Colors.red,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  Widget _buildButton(BuildContext context) {
    final isDisabled = !widget.canCheckIn && !_isSuccess;
    final config = _getButtonConfig();

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isDisabled ? null : _handleButtonTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: _isSuccess
              ? const Color(0xFF4CAF50)
              : context.startButtonChallengesPage,
          foregroundColor: Colors.white,
          disabledBackgroundColor: context.dashboardEcoTipText.withOpacity(0.2),
          disabledForegroundColor: context.dashboardEcoTipText,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: _isSuccess ? 0 : 2,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isLoading)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            else
              Icon(
                _isSuccess
                    ? Icons.check_circle
                    : isDisabled
                        ? Icons.block
                        : config.icon,
                size: 22,
              ),
            const SizedBox(width: 10),
            Text(
              _isSuccess
                  ? 'Checked In!'
                  : isDisabled
                      ? 'Already Checked In'
                      : config.label,
              style: const TextStyle(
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

  _ButtonConfig _getButtonConfig() {
    switch (widget.verificationType) {
      case VerificationType.selfAttestation:
        return _ButtonConfig(
          icon: Icons.verified_user_rounded,
          label: 'Confirm Completion',
        );
      case VerificationType.photoProof:
        return _ButtonConfig(
          icon: Icons.camera_alt_rounded,
          label: 'Add Photo Proof',
        );
      case VerificationType.dailyLog:
        return _ButtonConfig(
          icon: Icons.assignment_turned_in_rounded,
          label: 'Verify with Daily Log',
        );
    }
  }
}

class _ButtonConfig {
  final IconData icon;
  final String label;

  _ButtonConfig({required this.icon, required this.label});
}

/// Streak bonus indicator widget
class _StreakBonusIndicator extends StatelessWidget {
  final int streak;
  final double multiplier;

  const _StreakBonusIndicator({
    required this.streak,
    required this.multiplier,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasBonus = multiplier > 1.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: hasBonus
            ? const Color(0xFFFF5722).withOpacity(0.1)
            : (isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03)),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasBonus
              ? const Color(0xFFFF5722).withOpacity(0.3)
              : Colors.transparent,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 20,
            color: hasBonus ? const Color(0xFFFF5722) : context.dashboardEcoTipText,
          ),
          const SizedBox(width: 8),
          Text(
            '$streak day streak',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: hasBonus ? const Color(0xFFFF5722) : context.signUpTextHeader,
            ),
          ),
          if (hasBonus) ...[
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFFF5722),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${multiplier}x bonus',
                style: const TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Self-attestation confirmation dialog
class _SelfAttestationDialog extends StatelessWidget {
  final int? currentStreak;
  final double? streakMultiplier;
  final VoidCallback onConfirm;

  const _SelfAttestationDialog({
    this.currentStreak,
    this.streakMultiplier,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasStreakBonus = (streakMultiplier ?? 1.0) > 1.0;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.startButtonChallengesPage.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.verified_user_rounded,
                size: 40,
                color: context.startButtonChallengesPage,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Confirm Completion',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Did you complete today\'s challenge activity?',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.dashboardEcoTipText,
              ),
              textAlign: TextAlign.center,
            ),

            if (hasStreakBonus) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF5722).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 20,
                      color: Color(0xFFFF5722),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${streakMultiplier}x streak bonus active!',
                      style: const TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFFF5722),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.dashboardEcoTipText,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onConfirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.startButtonChallengesPage,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Yes, I did!',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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

/// Photo proof bottom sheet
class _PhotoProofSheet extends StatefulWidget {
  final String? challengeType;
  final Future<void> Function(File photo, String? note) onSubmit;

  const _PhotoProofSheet({
    this.challengeType,
    required this.onSubmit,
  });

  @override
  State<_PhotoProofSheet> createState() => _PhotoProofSheetState();
}

class _PhotoProofSheetState extends State<_PhotoProofSheet> {
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.only(
        top: 16,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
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
            const SizedBox(height: 20),

            Text(
              'Photo Verification',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Upload a photo as proof of completion',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.dashboardEcoTipText,
              ),
            ),
            const SizedBox(height: 24),

            PhotoProofCapture(
              challengeType: widget.challengeType,
              isSubmitting: _isSubmitting,
              onPhotoSelected: (photo) {
                // Photo selected - no additional state needed
              },
              onSubmit: (photo, note) async {
                setState(() => _isSubmitting = true);
                try {
                  await widget.onSubmit(photo, note);
                } finally {
                  if (mounted) {
                    setState(() => _isSubmitting = false);
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Photo approval success dialog
class _PhotoApprovalDialog extends StatelessWidget {
  final double confidence;
  final VoidCallback onDismiss;

  const _PhotoApprovalDialog({
    required this.confidence,
    required this.onDismiss,
  });

  String _getConfidenceLabel() {
    if (confidence >= 0.9) return 'Very High';
    if (confidence >= 0.7) return 'High';
    if (confidence >= 0.5) return 'Medium';
    return 'Low';
  }

  Color _getConfidenceColor() {
    if (confidence >= 0.9) return const Color(0xFF4CAF50);
    if (confidence >= 0.7) return const Color(0xFF8BC34A);
    if (confidence >= 0.5) return const Color(0xFFFF9800);
    return const Color(0xFFF44336);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confidencePercent = (confidence * 100).toInt();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                size: 40,
                color: Color(0xFF4CAF50),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Photo Verified!',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your check-in has been recorded',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.dashboardEcoTipText,
              ),
            ),
            const SizedBox(height: 20),
            // Confidence indicator
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withOpacity(0.05)
                    : Colors.black.withOpacity(0.03),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'AI Confidence',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 13,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getConfidenceColor().withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _getConfidenceLabel(),
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _getConfidenceColor(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: confidence,
                      minHeight: 8,
                      backgroundColor: isDark
                          ? Colors.white.withOpacity(0.1)
                          : Colors.black.withOpacity(0.1),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getConfidenceColor(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$confidencePercent% match',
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
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onDismiss,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Awesome!',
                  style: TextStyle(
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

/// Photo rejection error dialog
class _PhotoRejectionDialog extends StatelessWidget {
  final String errorMessage;
  final VoidCallback onRetry;

  const _PhotoRejectionDialog({
    required this.errorMessage,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF44336).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cancel_rounded,
                size: 40,
                color: Color(0xFFF44336),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Photo Rejected',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withOpacity(0.05)
                    : Colors.black.withOpacity(0.03),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                errorMessage,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  color: context.dashboardEcoTipText,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.dashboardEcoTipText,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                    label: const Text('Try Again'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.startButtonChallengesPage,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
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

/// Daily log check dialog
class _DailyLogCheckDialog extends StatelessWidget {
  final VoidCallback onNavigateToLog;
  final VoidCallback onCheckIn;

  const _DailyLogCheckDialog({
    required this.onNavigateToLog,
    required this.onCheckIn,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF2196F3).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.assignment_rounded,
                size: 40,
                color: Color(0xFF2196F3),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Daily Log Verification',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'This challenge requires you to log your daily electricity usage. Have you completed today\'s log?',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.dashboardEcoTipText,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Go to daily log button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onNavigateToLog,
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Go to Daily Log'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2196F3),
                  side: const BorderSide(color: Color(0xFF2196F3)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Already logged button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onCheckIn,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2196F3),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'I\'ve Already Logged Today',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 15,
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
