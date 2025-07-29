// // ignore_for_file: avoid_print
// // lib/app/router.dart

// import 'package:ecohealth/screens/create_post.dart';
// import 'package:ecohealth/screens/edit_profile_page.dart';
// import 'package:ecohealth/screens/helper_screens/comments_page.dart';
// import 'package:ecohealth/screens/helper_screens/help_feedback_page.dart';
// import 'package:ecohealth/screens/helper_screens/no_connection_screen.dart';
// import 'package:ecohealth/screens/main_screens/community_content_page.dart';
// import 'package:ecohealth/screens/main_screens/daily_challenge.dart';
// import 'package:ecohealth/screens/main_screens/dashboard_page.dart';
// import 'package:ecohealth/screens/helper_screens/main_navigation.dart';
// import 'package:ecohealth/screens/reset_password_page.dart';
// import 'package:ecohealth/screens/forgot_password_email.dart';
// import 'package:ecohealth/screens/sign_in_page.dart';
// import 'package:ecohealth/screens/main_screens/settings_page.dart';
// import 'package:ecohealth/screens/survey_page.dart';
// import 'package:ecohealth/screens/main_screens/track_page.dart';
// import 'package:ecohealth/widgets/privacy_policy.dart';
// import 'package:ecohealth/widgets/terms_of_service.dart';
// import 'package:go_router/go_router.dart';
// import '../screens/helper_screens/welcome_page.dart';
// import '../screens/sign_up_page.dart';
// import '../screens/register_page.dart';

// class AppRouter {
//   static final router = GoRouter(
//     initialLocation: '/dashboard',
//     routes: [
//       ShellRoute(
//         builder: (context, state, child) {
//           return MainNavigation(child: child);
//         },
//         routes: [
//           GoRoute(
//             path: '/dashboard',
//             pageBuilder:
//                 (context, state) =>
//                     NoTransitionPage(child: const DashboardScreen()),
//           ),
//           GoRoute(
//             path: '/track',
//             pageBuilder:
//                 (context, state) =>
//                     NoTransitionPage(child: const TrackScreen()),
//           ),
//           GoRoute(
//             path: '/challenges',
//             pageBuilder:
//                 (context, state) =>
//                     NoTransitionPage(child: const ChallengesScreen()),
//           ),
//           GoRoute(
//             path: '/community',
//             pageBuilder:
//                 (context, state) => NoTransitionPage(child: CommunityScreen()),
//           ),
//         ],
//       ),

//       GoRoute(
//         path: '/welcome',
//         builder: (context, state) => const WelcomePage(),
//       ),
//       GoRoute(path: '/signup', builder: (context, state) => const SignUpPage()),
//       GoRoute(
//         path: '/register',
//         builder: (context, state) => const RegisterPage(),
//       ),
//       GoRoute(path: '/survey', builder: (context, state) => const SurveyPage()),
//       GoRoute(
//         path: '/settings',
//         // Use pageBuilder with NoTransitionPage for consistent behavior
//         pageBuilder: (context, state) => NoTransitionPage(child: const SettingsPage()),
//       ),
//       GoRoute(
//         path: '/sign-in-page',
//         builder: (context, state) => const SignInPage(),
//       ),
//       GoRoute(
//         path: '/edit-profile',
//         builder: (context, state) => const EditProfilePage(),
//       ),
//       GoRoute(
//         path: '/privacy-policy',
//         builder: (context, state) => const PrivacyPolicyPage(),
//       ),
//       GoRoute(
//         path: '/terms-of-service',
//         builder: (context, state) => const TermsOfServicePage(),
//       ),
//       GoRoute(
//         path: '/forgot-password',
//         builder: (context, state) => const ForgotPasswordEmailSentPage(),
//       ),
//       GoRoute(
//         path: '/reset-password',
//         builder: (context, state) => const ResetPasswordPage(),
//       ),
//       GoRoute(
//         path: '/create-post',
//         builder: (context, state) => const CreatePostScreen(),
//       ),
//       GoRoute(
//         path: '/help-feedback',
//         builder: (context, state) => const HelpFeedbackScreen(),
//       ),
//       GoRoute(
//         path: '/comments',
//         builder: (context, state) {
//           final extra = state.extra as Map<String, dynamic>;
//           return CommentsPage(
//             postId: extra['postId'],
//             postContent: extra['postContent'],
//             userId: extra['userId'],
//             createdAt: extra['createdAt'],
//             initialCommentsCount: extra['commentsCount'],
//             imageUrl: extra['imageUrl'],
//           );
//         },
//       ),
//     ],
//   );
// }

// lib/app/router.dart
// lib/app/router.dart
// lib/app/router.dart

import 'package:ecohealth/screens/create_post.dart';
import 'package:ecohealth/screens/edit_profile_page.dart';
import 'package:ecohealth/screens/helper_screens/comments_page.dart';
import 'package:ecohealth/screens/helper_screens/help_feedback_page.dart';
import 'package:ecohealth/screens/helper_screens/no_connection_screen.dart';
import 'package:ecohealth/screens/main_screens/community_content_page.dart';
import 'package:ecohealth/screens/main_screens/daily_challenge.dart';
import 'package:ecohealth/screens/main_screens/dashboard_page.dart';
import 'package:ecohealth/screens/helper_screens/main_navigation.dart';
import 'package:ecohealth/screens/reset_password_page.dart';
import 'package:ecohealth/screens/forgot_password_email.dart';
import 'package:ecohealth/screens/sign_in_page.dart';
import 'package:ecohealth/screens/main_screens/settings_page.dart';
import 'package:ecohealth/screens/survey_page.dart';
import 'package:ecohealth/screens/main_screens/track_page.dart';
import 'package:ecohealth/services/auth_provider.dart';
import 'package:ecohealth/widgets/privacy_policy.dart';
import 'package:ecohealth/widgets/terms_of_service.dart';
import 'package:go_router/go_router.dart';
import '../screens/helper_screens/welcome_page.dart';
import '../screens/sign_up_page.dart';
import '../screens/register_page.dart';

class AppRouter {
  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      refreshListenable: authProvider,
      initialLocation: authProvider.isSignedIn ? '/dashboard' : '/welcome',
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
              path: '/track',
              pageBuilder:
                  (context, state) =>
                      NoTransitionPage(child: const TrackScreen()),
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
                  (context, state) => NoTransitionPage(child: CommunityScreen()),
            ),
            GoRoute(
              path: '/settings',
              pageBuilder: (context, state) => NoTransitionPage(child: const SettingsPage()),
            ),
          ],
        ),

        GoRoute(
          path: '/welcome',
          builder: (context, state) => const WelcomePage(),
        ),
        GoRoute(path: '/signup', builder: (context, state) => const SignUpPage()),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterPage(),
        ),
        GoRoute(path: '/survey', builder: (context, state) => const SurveyPage()),
        GoRoute(
          path: '/sign-in-page',
          builder: (context, state) => const SignInPage(),
        ),
        GoRoute(
          path: '/edit-profile',
          builder: (context, state) => const EditProfilePage(),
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
          path: '/comments',
          builder: (context, state) {
            final extra = state.extra as Map<String, dynamic>;
            return CommentsPage(
              postId: extra['postId'],
              postContent: extra['postContent'],
              userId: extra['userId'],
              createdAt: extra['createdAt'],
              initialCommentsCount: extra['commentsCount'],
              imageUrl: extra['imageUrl'],
            );
          },
        ),
      ],
    );
  }
}