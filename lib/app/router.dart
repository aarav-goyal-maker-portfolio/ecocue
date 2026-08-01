import 'package:ecohealth/constants/globals.dart';
import 'package:ecohealth/core/provider/connectivity_provider.dart';
import 'package:ecohealth/screens/helper_screens/blocked_users_page.dart';
import 'package:ecohealth/screens/helper_screens/set_goal_page.dart';
import 'package:ecohealth/screens/carbon_footprint_result_page.dart';
import 'package:ecohealth/screens/create_post.dart';
import 'package:ecohealth/screens/edit_profile_page.dart';
import 'package:ecohealth/screens/helper_screens/challenge_detail_screen.dart';
import 'package:ecohealth/screens/helper_screens/comments_page.dart';
import 'package:ecohealth/screens/helper_screens/daily_log/daily_log_page.dart';
import 'package:ecohealth/screens/helper_screens/daily_log_history_page.dart';
import 'package:ecohealth/screens/helper_screens/daily_log_detail_page.dart';
import 'package:ecohealth/screens/helper_screens/leaderboard_page.dart';
import 'package:ecohealth/screens/helper_screens/email_verification_page.dart';
import 'package:ecohealth/screens/helper_screens/community_discovery_screen.dart';
import 'package:ecohealth/screens/helper_screens/community_detail_screen.dart';
import 'package:ecohealth/screens/helper_screens/manage_communities_screen.dart';
import 'package:ecohealth/screens/helper_screens/create_community_request_screen.dart';
import 'package:ecohealth/models/community_models.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/screens/helper_screens/help_feedback_page.dart';
import 'package:ecohealth/screens/helper_screens/no_connection_screen.dart';
import 'package:ecohealth/screens/helper_screens/notification_permission_page.dart';
import 'package:ecohealth/screens/helper_screens/onboarding_page.dart';
import 'package:ecohealth/screens/helper_screens/update_required_page.dart';
import 'package:ecohealth/screens/main_screens/community_content_page.dart';
import 'package:ecohealth/screens/main_screens/daily_challenge.dart';
import 'package:ecohealth/screens/main_screens/dashboard_page.dart';
import 'package:ecohealth/screens/helper_screens/main_navigation.dart';
import 'package:ecohealth/widgets/common/animated_branch_container.dart';
import 'package:ecohealth/screens/register_page_via_google.dart';
import 'package:ecohealth/screens/reset_password_page.dart';
import 'package:ecohealth/screens/forgot_password_email.dart';
import 'package:ecohealth/screens/sign_in_page.dart';
import 'package:ecohealth/screens/main_screens/settings_page.dart';
import 'package:ecohealth/screens/survey_page.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:ecohealth/widgets/about_us_page.dart';
import 'package:ecohealth/widgets/privacy_policy.dart';
import 'package:ecohealth/widgets/terms_of_service.dart';
import 'package:ecohealth/screens/helper_screens/guest_results_page.dart';
import 'package:ecohealth/screens/helper_screens/guest_dashboard_page.dart';
import 'package:ecohealth/screens/helper_screens/country_selection_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../screens/helper_screens/welcome_page.dart';
import '../screens/sign_up_page.dart';
import '../screens/register_page.dart';

// Branch navigator keys are module-level on purpose: if the router is ever
// recreated, hoisted keys let each tab's Navigator state migrate to the new
// router instead of being silently dropped (which would defeat tab state
// retention).
final GlobalKey<NavigatorState> _dashboardBranchKey =
    GlobalKey<NavigatorState>(debugLabel: 'branch-dashboard');
final GlobalKey<NavigatorState> _dailyLogBranchKey =
    GlobalKey<NavigatorState>(debugLabel: 'branch-dailyLog');
final GlobalKey<NavigatorState> _challengesBranchKey =
    GlobalKey<NavigatorState>(debugLabel: 'branch-challenges');
final GlobalKey<NavigatorState> _communityBranchKey =
    GlobalKey<NavigatorState>(debugLabel: 'branch-community');

class AppRouter {
  static GoRouter createRouter(
    AuthProvider authProvider,
    ConnectivityProvider connectivityProvider,
  ) {
    return GoRouter(
      navigatorKey: navigatorKey,
      refreshListenable: Listenable.merge([authProvider, connectivityProvider]),
      // Always start with welcome page to avoid token validation issues
      initialLocation: '/welcome',
      redirect: (context, state) {
        final location = state.matchedLocation;
        final uri = state.uri;
        final isConnected = connectivityProvider.isConnected;

        if (!isConnected && location != '/no-connection') {
          final from = Uri.encodeComponent(uri.toString());
          return '/no-connection?from=$from';
        }

        if (isConnected && location == '/no-connection') {
          final from = uri.queryParameters['from'];
          if (from != null && from.isNotEmpty) {
            return Uri.decodeComponent(from);
          }
          return '/welcome';
        }

        final isSignedIn = authProvider.isSignedIn;

        // Define public routes
        final publicRoutes = {
          '/welcome',
          '/no-connection',
          '/update-required',
          '/country-selection',
          '/onboarding',
          '/notification-permission',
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
          // Guest mode routes (no auth required)
          '/guest-survey',
          '/guest-results',
          '/guest-dashboard',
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
        GoRoute(
          path: '/no-connection',
          pageBuilder:
              (context, state) => NoTransitionPage(
                key: state.pageKey,
                child: NoConnectionScreen(
                  onReconnect: () async {
                    final ok = await connectivityProvider.checkConnection();
                    if (!context.mounted || !ok) return;

                    final from = state.uri.queryParameters['from'];
                    if (from != null && from.isNotEmpty) {
                      context.go(Uri.decodeComponent(from));
                    } else {
                      context.go('/welcome');
                    }
                  },
                ),
              ),
        ),
        // Tab shell: branches keep their Navigator state across tab
        // switches (lazy-mounted on first visit), with a cross-fade between
        // them. Branch paths must survive verbatim — notification deep
        // links call globalRouter.go() with them.
        StatefulShellRoute(
          builder: (context, state, navigationShell) {
            return MainNavigation(shell: navigationShell);
          },
          navigatorContainerBuilder: (context, navigationShell, children) {
            return AnimatedBranchContainer(
              currentIndex: navigationShell.currentIndex,
              children: children,
            );
          },
          branches: [
            StatefulShellBranch(
              navigatorKey: _dashboardBranchKey,
              routes: [
                GoRoute(
                  path: '/dashboard',
                  pageBuilder: (context, state) => NoTransitionPage(
                      key: state.pageKey, child: const DashboardScreen()),
                ),
              ],
            ),
            StatefulShellBranch(
              navigatorKey: _dailyLogBranchKey,
              routes: [
                GoRoute(
                  path: '/daily-log-nav',
                  pageBuilder: (context, state) => NoTransitionPage(
                      key: state.pageKey, child: const DailyLogPage()),
                ),
              ],
            ),
            StatefulShellBranch(
              navigatorKey: _challengesBranchKey,
              routes: [
                GoRoute(
                  path: '/challenges',
                  pageBuilder: (context, state) => NoTransitionPage(
                      key: state.pageKey, child: const ChallengesScreen()),
                ),
              ],
            ),
            StatefulShellBranch(
              navigatorKey: _communityBranchKey,
              routes: [
                GoRoute(
                  path: '/community',
                  pageBuilder: (context, state) => NoTransitionPage(
                      key: state.pageKey, child: CommunityScreen()),
                ),
              ],
            ),
          ],
        ),

        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsPage(),
        ),

        GoRoute(
          path: '/welcome',
          pageBuilder:
              (context, state) => NoTransitionPage(
                key: state.pageKey,
                child: const WelcomePage(),
              ),
        ),
        GoRoute(
          path: '/country-selection',
          builder: (context, state) => const CountrySelectionPage(),
        ),
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => const OnboardingPage(),
        ),
        // Guest mode routes
        GoRoute(
          path: '/guest-survey',
          builder: (context, state) => const SurveyPage(isGuestMode: true),
        ),
        GoRoute(
          path: '/guest-results',
          builder: (context, state) => const GuestResultsPage(),
        ),
        GoRoute(
          path: '/guest-dashboard',
          builder: (context, state) => const GuestDashboardPage(),
        ),
        GoRoute(
          path: '/update-required',
          pageBuilder: (context, state) => NoTransitionPage(
            key: state.pageKey,
            child: const UpdateRequiredPage(),
          ),
        ),
        GoRoute(
          path: '/notification-permission',
          builder: (context, state) => NotificationPermissionPage(
            from: state.uri.queryParameters['from'],
          ),
        ),
        GoRoute(
          path: '/signup',
          builder: (context, state) {
            final isGuestConversion = state.uri.queryParameters['guest'] == 'true';
            return SignUpPage(isGuestConversion: isGuestConversion);
          },
        ),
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
            final data = state.extra as Map<String, String?>;
            return RegisterPageGoogleLogin(
              email: data['email'] ?? '',
              guestCountry: data['country'],
              guestMigrated: data['migrated'] == 'true',
            );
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
            // Get breakdown data from extra if available
            final extra = state.extra as Map<String, dynamic>?;
            return CarbonFootprintResultPage(
              carbonFootprint: footprint,
              electricityCarbon: extra?['electricity']?.toDouble(),
              homeFuelsCarbon: extra?['homeFuels']?.toDouble(),
              transportCarbon: extra?['transport']?.toDouble(),
              flightsCarbon: extra?['flights']?.toDouble(),
              foodCarbon: extra?['food']?.toDouble(),
              lifestyleCarbon: extra?['lifestyle']?.toDouble(),
              country: extra?['country'] as String?,
              fromDashboard: extra?['fromDashboard'] ?? false,
              carbonData: extra?['carbonData'] is Map
                  ? Map<String, dynamic>.from(extra!['carbonData'] as Map)
                  : null,
            );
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
          builder: (context, state) {
            final extra = state.extra as Map<String, dynamic>?;
            final communityId = extra?['communityId'] as String?;
            final communityName = extra?['communityName'] as String?;
            return CreatePostScreen(
              communityId: communityId,
              communityName: communityName,
            );
          },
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
          builder: (context, state) => const DailyLogPage(),
        ),
        GoRoute(
          path: '/daily-log-history',
          builder: (context, state) => const DailyLogHistoryPage(),
        ),
        GoRoute(
          path: '/leaderboard',
          builder: (context, state) => const LeaderboardPage(),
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
              (context, state) =>
                  ChallengeDetailsScreen(challengeData: state.extra),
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

        // Community routes
        GoRoute(
          path: '/community-discovery',
          builder: (context, state) => const CommunityDiscoveryScreen(),
        ),
        GoRoute(
          path: '/community-detail/:id',
          builder: (context, state) {
            final communityId = state.pathParameters['id']!;
            final community = state.extra as Community?;
            return CommunityDetailScreen(
              communityId: communityId,
              initialCommunity: community,
            );
          },
        ),
        GoRoute(
          path: '/manage-communities',
          builder: (context, state) => const ManageCommunitiesScreen(),
        ),
        GoRoute(
          path: '/blocked-users',
          builder: (context, state) => const BlockedUsersPage(),
        ),
        GoRoute(
          path: '/set-goal',
          builder: (context, state) => SetGoalPage(
            onboarding: state.uri.queryParameters['onboarding'] == 'true',
          ),
        ),
        GoRoute(
          path: '/create-community-request',
          builder: (context, state) => const CreateCommunityRequestScreen(),
        ),
      ],
    );
  }
}
