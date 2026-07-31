// ignore_for_file: avoid_print

import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/provider/user_profile_provider.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/services/guest_session_service.dart';
import 'package:ecohealth/services/onboarding_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Modern Google Sign-in Button
class ModernGoogleButton extends StatefulWidget {
  final Color accentGreen;
  final bool isDark;

  const ModernGoogleButton({
    super.key,
    required this.accentGreen,
    required this.isDark,
  });

  @override
  State<ModernGoogleButton> createState() => _ModernGoogleButtonState();
}

class _ModernGoogleButtonState extends State<ModernGoogleButton> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _isLoading ? null : () => _handleGoogleSignIn(context),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              widget.accentGreen,
              widget.accentGreen.withAlpha(220),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: widget.accentGreen.withAlpha(50),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: _isLoading
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        widget.isDark ? Colors.black : Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Signing in...',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: widget.isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    widget.isDark
                        ? 'assets/images/google_logo.png'
                        : 'assets/images/google_logo_white.png',
                    width: 24,
                    height: 24,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.g_mobiledata_rounded,
                      size: 24,
                      color: widget.isDark ? Colors.black : Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Continue with Google',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: widget.isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _handleGoogleSignIn(BuildContext context) async {
    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    // Capture providers before async gaps
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final ecoPointsProvider = context.read<EcoPointsProvider>();
    final userProfileProvider = context.read<UserProfileProvider>();

    try {
      print('Starting Google Sign-In process...');

      final result = await TokenManager.signInWithGoogle();
      String email = result?['email'] ?? '';
      bool isProfileComplete = result?['isProfileComplete'] ?? false;

      if (result?['success'] == true) {
        await authProvider.signIn(); // Await to ensure FCM token is registered

        // Refresh EcoPoints and UserProfile data after login (await both)
        await Future.wait([
          ecoPointsProvider.refreshProfile(forceRefresh: true),
          userProfileProvider.refreshProfile(forceRefresh: true),
        ]);

        // Precache profile picture if available
        final profilePictureUrl = userProfileProvider.profilePictureUrl;
        if (mounted && profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
          precacheImage(NetworkImage(profilePictureUrl), context).catchError((_) {});
        }

        print('Google Sign-In successful');

        // Check if there's guest survey data to migrate
        final hasGuestData = await GuestSessionService.hasCompletedSurvey();
        // Save guest country BEFORE migration (migration clears guest data)
        final guestCountry = await GuestSessionService.getCountry();

        bool migrated = false;
        if (hasGuestData) {
          print('Migrating guest survey data...');
          migrated = await OnboardingService.migrateGuestData();
          if (migrated) {
            print('Guest data migrated successfully');
            // Refresh providers again after migration to get updated ecopoints and profile
            await Future.wait([
              ecoPointsProvider.refreshProfile(forceRefresh: true),
              userProfileProvider.refreshProfile(forceRefresh: true),
            ]);
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                hasGuestData
                    ? 'Account created! Your data has been saved.'
                    : 'Successfully signed in with Google!',
                style: const TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: widget.accentGreen,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              duration: const Duration(seconds: 2),
            ),
          );

          // Always check if profile is complete, even after guest data migration
          if (isProfileComplete) {
            context.go('/dashboard');
          } else {
            context.go('/register-google', extra: {
              'email': email,
              'country': guestCountry,
              // Survey answers already migrated to the account — the profile
              // page must not send the user back through the survey (U5).
              if (migrated) 'migrated': 'true',
            });
          }
        }
      } else {
        final errorMessage = result?['error'] ?? 'Google Sign-in failed';
        print('Google Sign-In failed: $errorMessage');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Sign-in failed. Please try again.',
                style: TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: Colors.red.shade600,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      }
    } catch (error) {
      print('Unexpected error during Google Sign-In: $error');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'An unexpected error occurred',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

/// Modern Apple Sign-in Button (iOS only)
class ModernAppleButton extends StatefulWidget {
  final Color accentGreen;
  final bool isDark;

  const ModernAppleButton({
    super.key,
    required this.accentGreen,
    required this.isDark,
  });

  @override
  State<ModernAppleButton> createState() => _ModernAppleButtonState();
}

class _ModernAppleButtonState extends State<ModernAppleButton> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _isLoading ? null : () => _handleAppleSignIn(context),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: widget.isDark ? Colors.white : Colors.black,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: (widget.isDark ? Colors.white : Colors.black).withAlpha(30),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: _isLoading
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        widget.isDark ? Colors.black : Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Signing in...',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: widget.isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.apple,
                    size: 28,
                    color: widget.isDark ? Colors.black : Colors.white,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Continue with Apple',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: widget.isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _handleAppleSignIn(BuildContext context) async {
    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    // Capture providers before async gaps
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final ecoPointsProvider = context.read<EcoPointsProvider>();
    final userProfileProvider = context.read<UserProfileProvider>();

    try {
      print('Starting Apple Sign-In process...');

      final result = await TokenManager.signInWithApple();
      String email = result?['email'] ?? '';
      bool isProfileComplete = result?['isProfileComplete'] ?? false;

      if (result?['success'] == true) {
        await authProvider.signIn(); // Await to ensure FCM token is registered

        // Refresh EcoPoints and UserProfile data after login (await both)
        await Future.wait([
          ecoPointsProvider.refreshProfile(forceRefresh: true),
          userProfileProvider.refreshProfile(forceRefresh: true),
        ]);

        // Precache profile picture if available
        final profilePictureUrl = userProfileProvider.profilePictureUrl;
        if (mounted && profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
          precacheImage(NetworkImage(profilePictureUrl), context).catchError((_) {});
        }

        print('Apple Sign-In successful');

        // Check if there's guest survey data to migrate
        final hasGuestData = await GuestSessionService.hasCompletedSurvey();
        // Save guest country BEFORE migration (migration clears guest data)
        final guestCountry = await GuestSessionService.getCountry();

        bool migrated = false;
        if (hasGuestData) {
          print('Migrating guest survey data...');
          migrated = await OnboardingService.migrateGuestData();
          if (migrated) {
            print('Guest data migrated successfully');
            // Refresh providers again after migration to get updated ecopoints and profile
            await Future.wait([
              ecoPointsProvider.refreshProfile(forceRefresh: true),
              userProfileProvider.refreshProfile(forceRefresh: true),
            ]);
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                hasGuestData
                    ? 'Account created! Your data has been saved.'
                    : 'Successfully signed in with Apple!',
                style: const TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: widget.accentGreen,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              duration: const Duration(seconds: 2),
            ),
          );

          // Always check if profile is complete, even after guest data migration
          if (isProfileComplete) {
            context.go('/dashboard');
          } else {
            context.go('/register-google', extra: {
              'email': email,
              'country': guestCountry,
              // Survey answers already migrated to the account — the profile
              // page must not send the user back through the survey (U5).
              if (migrated) 'migrated': 'true',
            });
          }
        }
      } else {
        final errorMessage = result?['error'] ?? 'Apple Sign-in failed';
        print('Apple Sign-In failed: $errorMessage');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                errorMessage.contains('cancelled')
                    ? 'Sign-in cancelled'
                    : 'Sign-in failed. Please try again.',
                style: const TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: Colors.red.shade600,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      }
    } catch (error) {
      print('Unexpected error during Apple Sign-In: $error');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'An unexpected error occurred',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

/// Compact Google Button for side-by-side layout
class CompactGoogleButton extends StatefulWidget {
  final Color accentGreen;
  final bool isDark;

  const CompactGoogleButton({
    super.key,
    required this.accentGreen,
    required this.isDark,
  });

  @override
  State<CompactGoogleButton> createState() => _CompactGoogleButtonState();
}

class _CompactGoogleButtonState extends State<CompactGoogleButton> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _isLoading ? null : () => _handleGoogleSignIn(context),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              widget.accentGreen,
              widget.accentGreen.withAlpha(220),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: widget.accentGreen.withAlpha(50),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: _isLoading
            ? const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                  ),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    widget.isDark
                        ? 'assets/images/google_logo.png'
                        : 'assets/images/google_logo_white.png',
                    width: 22,
                    height: 22,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.g_mobiledata_rounded,
                      size: 22,
                      color: widget.isDark ? Colors.black : Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Google',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: widget.isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _handleGoogleSignIn(BuildContext context) async {
    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final ecoPointsProvider = context.read<EcoPointsProvider>();
    final userProfileProvider = context.read<UserProfileProvider>();

    try {
      final result = await TokenManager.signInWithGoogle();
      String email = result?['email'] ?? '';
      bool isProfileComplete = result?['isProfileComplete'] ?? false;

      if (result?['success'] == true) {
        await authProvider.signIn();

        await Future.wait([
          ecoPointsProvider.refreshProfile(forceRefresh: true),
          userProfileProvider.refreshProfile(forceRefresh: true),
        ]);

        final profilePictureUrl = userProfileProvider.profilePictureUrl;
        if (mounted && profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
          precacheImage(NetworkImage(profilePictureUrl), context).catchError((_) {});
        }

        final hasGuestData = await GuestSessionService.hasCompletedSurvey();
        // Save guest country BEFORE migration (migration clears guest data)
        final guestCountry = await GuestSessionService.getCountry();

        bool migrated = false;
        if (hasGuestData) {
          migrated = await OnboardingService.migrateGuestData();
          if (migrated) {
            // Refresh providers again after migration to get updated ecopoints and profile
            await Future.wait([
              ecoPointsProvider.refreshProfile(forceRefresh: true),
              userProfileProvider.refreshProfile(forceRefresh: true),
            ]);
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                hasGuestData
                    ? 'Account created! Your data has been saved.'
                    : 'Successfully signed in with Google!',
                style: const TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: widget.accentGreen,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: const Duration(seconds: 2),
            ),
          );

          if (isProfileComplete) {
            context.go('/dashboard');
          } else {
            context.go('/register-google', extra: {
              'email': email,
              'country': guestCountry,
              // Survey answers already migrated to the account — the profile
              // page must not send the user back through the survey (U5).
              if (migrated) 'migrated': 'true',
            });
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Sign-in failed. Please try again.', style: TextStyle(fontFamily: 'Lexend')),
              backgroundColor: Colors.red.shade600,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('An unexpected error occurred', style: TextStyle(fontFamily: 'Lexend')),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

/// Compact Apple Button for side-by-side layout (iOS only)
class CompactAppleButton extends StatefulWidget {
  final Color accentGreen;
  final bool isDark;

  const CompactAppleButton({
    super.key,
    required this.accentGreen,
    required this.isDark,
  });

  @override
  State<CompactAppleButton> createState() => _CompactAppleButtonState();
}

class _CompactAppleButtonState extends State<CompactAppleButton> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _isLoading ? null : () => _handleAppleSignIn(context),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: widget.isDark ? Colors.white : Colors.black,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: (widget.isDark ? Colors.white : Colors.black).withAlpha(30),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: _isLoading
            ? Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      widget.isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.apple,
                    size: 24,
                    color: widget.isDark ? Colors.black : Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Apple',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: widget.isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _handleAppleSignIn(BuildContext context) async {
    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final ecoPointsProvider = context.read<EcoPointsProvider>();
    final userProfileProvider = context.read<UserProfileProvider>();

    try {
      final result = await TokenManager.signInWithApple();
      String email = result?['email'] ?? '';
      bool isProfileComplete = result?['isProfileComplete'] ?? false;

      if (result?['success'] == true) {
        await authProvider.signIn();

        await Future.wait([
          ecoPointsProvider.refreshProfile(forceRefresh: true),
          userProfileProvider.refreshProfile(forceRefresh: true),
        ]);

        final profilePictureUrl = userProfileProvider.profilePictureUrl;
        if (mounted && profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
          precacheImage(NetworkImage(profilePictureUrl), context).catchError((_) {});
        }

        final hasGuestData = await GuestSessionService.hasCompletedSurvey();
        // Save guest country BEFORE migration (migration clears guest data)
        final guestCountry = await GuestSessionService.getCountry();

        bool migrated = false;
        if (hasGuestData) {
          migrated = await OnboardingService.migrateGuestData();
          if (migrated) {
            // Refresh providers again after migration to get updated ecopoints and profile
            await Future.wait([
              ecoPointsProvider.refreshProfile(forceRefresh: true),
              userProfileProvider.refreshProfile(forceRefresh: true),
            ]);
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                hasGuestData
                    ? 'Account created! Your data has been saved.'
                    : 'Successfully signed in with Apple!',
                style: const TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: widget.accentGreen,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: const Duration(seconds: 2),
            ),
          );

          if (isProfileComplete) {
            context.go('/dashboard');
          } else {
            context.go('/register-google', extra: {
              'email': email,
              'country': guestCountry,
              // Survey answers already migrated to the account — the profile
              // page must not send the user back through the survey (U5).
              if (migrated) 'migrated': 'true',
            });
          }
        }
      } else {
        final errorMessage = result?['error'] ?? 'Apple Sign-in failed';
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                errorMessage.contains('cancelled') ? 'Sign-in cancelled' : 'Sign-in failed. Please try again.',
                style: const TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: Colors.red.shade600,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('An unexpected error occurred', style: TextStyle(fontFamily: 'Lexend')),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

/// Modern Email Button
class ModernEmailButton extends StatelessWidget {
  final Color textColor;
  final Color accentGreen;
  final bool isDark;

  const ModernEmailButton({
    super.key,
    required this.textColor,
    required this.accentGreen,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        context.push('/register');
      },
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withAlpha(10) : Colors.black.withAlpha(5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accentGreen.withAlpha(60),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.email_outlined,
              size: 20,
              color: textColor,
            ),
            const SizedBox(width: 12),
            Text(
              'Continue with Email',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Legacy widgets kept for backward compatibility

class SignUpWithEmailButton extends StatelessWidget {
  final dynamic palette;

  const SignUpWithEmailButton({super.key, required this.palette});

  @override
  Widget build(BuildContext context) {
    return ModernEmailButton(
      textColor: palette.textPrimary,
      accentGreen: palette.accent,
      isDark: palette.isDark,
    );
  }
}

class ContinueWithGoogleButton extends StatelessWidget {
  final dynamic palette;

  const ContinueWithGoogleButton({super.key, required this.palette});

  @override
  Widget build(BuildContext context) {
    return ModernGoogleButton(
      accentGreen: palette.accent,
      isDark: palette.isDark,
    );
  }
}

class AlreadyHaveAccountRow extends StatelessWidget {
  final dynamic palette;

  const AlreadyHaveAccountRow({super.key, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Already have an account? ',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 14,
            color: palette.textSecondary,
          ),
        ),
        GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            context.push('/sign-in-page');
          },
          child: Text(
            'Sign in',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: palette.accent,
            ),
          ),
        ),
      ],
    );
  }
}
