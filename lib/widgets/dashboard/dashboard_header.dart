import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/provider/user_profile_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/widgets/cached_profile_image.dart';

/// Dashboard greeting row: date kicker + first name on the left, avatar on
/// the right (tap → settings).
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final userProfile = context.watch<UserProfileProvider>().profile;
    final String userName =
        userProfile?['name'] ?? userProfile?['displayName'] ?? 'there';
    final firstName = userName.split(' ').first;
    final profilePictureUrl = userProfile?['profilePictureUrl'];
    final dateKicker =
        DateFormat('EEEE, MMM d').format(DateTime.now()).toUpperCase();

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dateKicker,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: context.eco.textSecondary,
                ),
              ),
              const SizedBox(height: EcoTokens.s4),
              Text(
                'Hi, $firstName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: context.eco.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: EcoTokens.s16),
        Semantics(
          button: true,
          label: 'Profile and settings',
          child: GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              context.push('/settings');
            },
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: context.eco.glow.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: CachedProfileImage(
                imageUrl: profilePictureUrl,
                size: 48,
                fallbackInitial: firstName,
                showBorder: true,
                borderColor: context.eco.glow.withValues(alpha: 0.5),
                borderWidth: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
