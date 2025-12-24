import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/models/challenge_models.dart';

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
