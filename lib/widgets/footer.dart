import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class FooterCustom extends StatelessWidget {
  const FooterCustom({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 12,
          color: Colors.white60,
        ),
        children: [
          TextSpan(
            text: 'By signing up, you agree to our ',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              color: context.eco.textSecondary,
            ),
          ),
          WidgetSpan(
            child: GestureDetector(
              onTap: () => context.push('/terms-of-service'),
              child: Text(
                'Terms of Service',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  color: context.eco.textSecondary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          TextSpan(
            text: ' and\n ',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              color: context.eco.textSecondary,
            ),
          ),
          WidgetSpan(
            child: GestureDetector(
              onTap: () => context.push('/privacy-policy'),
              child: Text(
                'Privacy Policy',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  color: context.eco.textSecondary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          TextSpan(
            text: '.',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              color: context.eco.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}