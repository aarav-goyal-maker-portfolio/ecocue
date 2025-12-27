import 'package:ecohealth/constants/globals.dart';
import 'package:ecohealth/screens/carbon_footprint_result_page.dart';
import 'package:ecohealth/screens/create_post.dart';
import 'package:ecohealth/screens/edit_profile_page.dart';
import 'package:ecohealth/screens/helper_screens/challenge_detail_screen.dart';
import 'package:ecohealth/screens/helper_screens/comments_page.dart';
import 'package:ecohealth/screens/helper_screens/daily_log_page.dart';
import 'package:ecohealth/screens/helper_screens/daily_log_history_page.dart';
import 'package:ecohealth/screens/helper_screens/daily_log_detail_page.dart';
import 'package:ecohealth/screens/helper_screens/email_verification_page.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/screens/helper_screens/help_feedback_page.dart';
import 'package:ecohealth/screens/helper_screens/no_connection_screen.dart';
import 'package:ecohealth/screens/helper_screens/onboarding_page.dart';
import 'package:ecohealth/screens/main_screens/community_content_page.dart';
import 'package:ecohealth/screens/main_screens/daily_challenge.dart';
import 'package:ecohealth/screens/main_screens/dashboard_page.dart';
import 'package:ecohealth/screens/helper_screens/main_navigation.dart';
import 'package:ecohealth/screens/register_page_via_google.dart';
import 'package:ecohealth/screens/reset_password_page.dart';
import 'package:ecohealth/screens/forgot_password_email.dart';
import 'package:ecohealth/screens/sign_in_page.dart';
import 'package:ecohealth/screens/main_screens/settings_page.dart';
import 'package:ecohealth/screens/survey_page.dart';
import 'package:ecohealth/screens/main_screens/track_page.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:ecohealth/widgets/about_us_page.dart';
import 'package:ecohealth/widgets/privacy_policy.dart';
import 'package:ecohealth/widgets/terms_of_service.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../screens/helper_screens/welcome_page.dart';
import '../screens/sign_up_page.dart';
import '../screens/register_page.dart';

class AppRouter {
  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      refreshListenable: authProvider,
      // Always start with welcome page to avoid token validation issues
      initialLocation: '/welcome',
      redirect: (context, state) {
        final isSignedIn = authProvider.isSignedIn;
        final location = state.matchedLocation;
        final uri = state.uri;

        // Define public routes
        final publicRoutes = {
          '/welcome',
          '/onboarding',
          '/signup',
          '/email-verification',
          '/register',
          '/register-google',
          '/sign-in-page',
          '/survey',
          '/forgot-password',
          '/reset-password',
          '/privacy-policy',
          '/terms-of-service',
        };

        // ALWAYS allow survey with force parameter (for reset progress)
        if (location == '/survey' && uri.queryParameters['force'] == 'true') {
          return null;
        }

        // Allow logged-in users to access survey (for reset progress functionality)
        if (isSignedIn && location == '/survey') {
          return null; // Allow navigation to survey
        }

        // If not logged in and trying to access protected route
        if (!isSignedIn && !publicRoutes.contains(location)) {
          return '/welcome';
        }

        return null;
      },
      routes: [
        ShellRoute(
          builder: (context, state, child) {
            return MainNavigation(child: child);
          },
          routes: [
            GoRoute(
              path: '/dashboard',
              pageBuilder:
                  (context, state) =>
                      NoTransitionPage(child: const DashboardScreen()),
            ),
            GoRoute(
              path: '/daily-log-nav',
              pageBuilder:
                  (context, state) =>
                      NoTransitionPage(child: DailyLogPage(steps: 0)),
            ),
            GoRoute(
              path: '/challenges',
              pageBuilder:
                  (context, state) =>
                      NoTransitionPage(child: const ChallengesScreen()),
            ),
            GoRoute(
              path: '/community',
              pageBuilder:
                  (context, state) =>
                      NoTransitionPage(child: CommunityScreen()),
            ),
          ],
        ),

        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsPage(),
        ),

        GoRoute(
          path: '/welcome',
          pageBuilder: (context, state) {
            return CustomTransitionPage(
              key: state.pageKey,
              transitionDuration: const Duration(milliseconds: 650),
              reverseTransitionDuration: const Duration(milliseconds: 650),
              child: const WelcomePage(),
              transitionsBuilder: (
                context,
                animation,
                secondaryAnimation,
                child,
              ) {
                final curved = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                  reverseCurve: Curves.easeInCubic,
                );

                return FadeTransition(
                  opacity: curved,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 1.06, end: 1.0).animate(curved),
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, -0.02),
                        end: Offset.zero,
                      ).animate(curved),
                      child: child,
                    ),
                  ),
                );
              },
            );
          },
        ),
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => const OnboardingPage(),
        ),
        GoRoute(path: '/signup', builder: (context, state) => SignUpPage()),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterPage(),
        ),
        GoRoute(
          path: '/email-verification',
          builder: (context, state) {
            final email = state.uri.queryParameters['email'] ?? '';
            final password = state.uri.queryParameters['password'] ?? '';
            return EmailVerificationPage(email: email, password: password);
          },
        ),
        GoRoute(
          path: '/register-google',
          builder: (context, state) {
            final email = state.extra as String;
            return RegisterPageGoogleLogin(email: email);
          },
        ),
        GoRoute(
          path: '/survey',
          builder: (context, state) {
            final forceReset = state.uri.queryParameters['force'] == 'true';
            return SurveyPage(forceReset: forceReset);
          },
        ),
        GoRoute(
          path: '/sign-in-page',
          builder: (context, state) => const SignInPage(),
        ),
        GoRoute(
          path: '/edit-profile',
          builder: (context, state) => const EditProfilePage(),
        ),
        GoRoute(
          path: '/carbon-footprint-result/:footprint',
          builder: (context, state) {
            final footprint = double.parse(state.pathParameters['footprint']!);
            return CarbonFootprintResultPage(carbonFootprint: footprint);
          },
        ),
        GoRoute(
          path: '/privacy-policy',
          builder: (context, state) => const PrivacyPolicyPage(),
        ),
        GoRoute(
          path: '/terms-of-service',
          builder: (context, state) => const TermsOfServicePage(),
        ),
        GoRoute(
          path: '/forgot-password',
          builder: (context, state) => const ForgotPasswordEmailSentPage(),
        ),
        GoRoute(
          path: '/reset-password',
          builder: (context, state) => const ResetPasswordPage(),
        ),
        GoRoute(
          path: '/create-post',
          builder: (context, state) => const CreatePostScreen(),
        ),
        GoRoute(
          path: '/help-feedback',
          builder: (context, state) => const HelpFeedbackScreen(),
        ),
        GoRoute(
          path: '/about-us',
          builder: (context, state) => const AboutUsPage(),
        ),
        GoRoute(
          path: '/daily-log',
          builder: (context, state) {
            final steps = state.extra as int? ?? 0; // fallback just in case
            return DailyLogPage(steps: steps);
          },
        ),
        GoRoute(
          path: '/daily-log-history',
          builder: (context, state) => const DailyLogHistoryPage(),
        ),
        GoRoute(
          path: '/daily-log-detail',
          builder: (context, state) {
            final log = state.extra as DailyLog;
            return DailyLogDetailPage(log: log);
          },
        ),

        GoRoute(
          path: '/challenge-details',
          builder:
              (context, state) => ChallengeDetailsScreen(
                challengeData: state.extra,
              ),
        ),
        GoRoute(
          path: '/comments',
          builder: (context, state) {
            final extra = state.extra as Map<String, dynamic>;
            return CommentsPage(
              profilePictureUrl: extra['profilePictureUrl'],
              postId: extra['postId'],
              postContent: extra['postContent'],
              userId: extra['userId'],
              createdAt: extra['createdAt'],
              initialCommentsCount: extra['commentsCount'],
              imageUrl: extra['imageUrl'],
              userName: extra['userName'],
            );
          },
        ),
      ],
    );
  }
}
