# EcoCue - Environmental Impact Tracking Application

## Table of Contents
1. [Project Overview](#project-overview)
2. [Architecture & Tech Stack](#architecture--tech-stack)
3. [Project Structure](#project-structure)
4. [Authentication System](#authentication-system)
5. [Core Features](#core-features)
6. [Backend Integration](#backend-integration)
7. [State Management](#state-management)
8. [Navigation System](#navigation-system)
9. [Firebase Configuration](#firebase-configuration)
10. [Build & Deployment](#build--deployment)
11. [Development Guide](#development-guide)
12. [Troubleshooting](#troubleshooting)

---

## Project Overview

**EcoCue** is a cross-platform mobile application built with Flutter that enables users to track their environmental impact, participate in sustainability challenges, and build healthier eco-friendly habits.

### Key Information
- **App Name**: EcoCue
- **Package Name**: `com.ecocue.health`
- **Current Version**: 3.2.1+12
- **Min SDK**: Android 26 (Oreo 8.0), iOS 15.0
- **Target SDK**: Android 35, iOS 18.2
- **Backend URL**: https://bckn.bytespheredigital.com
- **Firebase Project**: ecocue-eb2d3

---

## Architecture & Tech Stack

### Flutter & Dart
- **Flutter SDK**: ^3.7.0
- **Language**: Dart ^3.7.0
- **Architecture Pattern**: Provider-based state management with service layer architecture

### Core Dependencies

#### Authentication & Firebase
```yaml
firebase_core: ^4.0.0          # Firebase initialization
firebase_auth: ^6.0.0          # Firebase Authentication
firebase_messaging: ^16.0.0    # Push notifications
google_sign_in: ^7.1.1         # Google OAuth (currently commented out in UI)
sign_in_with_apple: ^7.0.1     # Apple Sign-In
```

#### Navigation & Routing
```yaml
go_router: ^16.0.0             # Declarative routing with redirect logic
```

#### State Management & Data Persistence
```yaml
provider: ^6.1.5               # State management
shared_preferences: ^2.5.3     # Local storage for tokens and user data
```

#### UI & Visualization
```yaml
fl_chart: ^1.0.0              # Charts for carbon footprint visualization
flutter_animate: ^4.5.2       # Animations
font_awesome_flutter: ^10.8.0 # Icons
```

#### Device & Platform Integration
```yaml
pedometer: ^4.1.1             # Step counting
device_info_plus: ^11.5.0     # Device information
connectivity_plus: ^6.1.4     # Network status monitoring
permission_handler: ^12.0.1   # Runtime permissions
```

#### Media & Content
```yaml
image_picker: ^1.1.2          # Image selection for posts
video_player: ^2.10.0         # Video playback
webview_flutter: ^4.13.0      # In-app browser
```

#### Utilities
```yaml
http: ^1.4.0                  # API requests
intl: ^0.20.2                 # Internationalization & date formatting
timezone: ^0.10.1             # Timezone handling
path: ^1.9.1                  # Path manipulation
```

---

## Project Structure

```
lib/
├── app/
│   ├── app.dart                    # Main app widget with theme & provider setup
│   └── router.dart                 # GoRouter configuration with auth guards
│
├── constants/
│   ├── AppColors.dart             # Color palette for light/dark themes
│   ├── globals.dart               # Global variables (step count)
│   └── global_secrets.dart        # API keys and secrets (gitignored)
│
├── core/
│   ├── provider/                  # State management providers
│   └── theme/
│       └── app_theme.dart         # Theme definitions (light/dark mode)
│
├── models/
│   └── ai_tip_models.dart         # Data models for AI tips
│
├── screens/
│   ├── main_screens/              # Primary navigation screens
│   │   ├── dashboard_page.dart   # Home dashboard with stats
│   │   ├── daily_challenge.dart  # Daily eco-challenges
│   │   ├── community_content_page.dart  # Social feed
│   │   ├── track_page.dart       # Carbon footprint tracking
│   │   └── settings_page.dart    # User settings
│   │
│   ├── helper_screens/           # Supporting screens
│   │   ├── welcome_page.dart     # Entry screen
│   │   ├── onboarding_page.dart  # First-time user onboarding
│   │   ├── main_navigation.dart  # Bottom nav wrapper
│   │   ├── daily_log_page.dart   # Daily activity logging
│   │   ├── email_verification_page.dart
│   │   ├── challenge_detail_screen.dart
│   │   ├── comments_page.dart    # Post comments
│   │   ├── help_feedback_page.dart
│   │   └── no_connection_screen.dart
│   │
│   ├── sign_up_page.dart          # Initial signup
│   ├── sign_in_page.dart          # Login screen
│   ├── email_signup_page.dart     # Email registration form
│   ├── register_page.dart         # Profile setup after email signup
│   ├── register_page_via_google.dart  # Profile setup after Google signin
│   ├── forgot_password_email.dart
│   ├── reset_password_page.dart
│   ├── survey_page.dart           # Initial carbon footprint survey
│   ├── create_post.dart           # Community post creation
│   ├── edit_profile_page.dart
│   └── carbon_footprint_result_page.dart
│
├── services/
│   ├── token_manager.dart         # JWT & Firebase token management
│   ├── api_service.dart           # Backend HTTP client
│   ├── auth_service.dart          # Authentication logic
│   ├── auth_provider_for_screen.dart  # Auth state provider
│   ├── notification_service.dart  # FCM push notifications
│   ├── footprint_service.dart     # Carbon footprint calculations
│   ├── post_service.dart          # Community posts CRUD
│   └── ai_tips_service.dart       # AI-generated eco tips
│
├── widgets/
│   ├── sign_up_page_widgets.dart
│   ├── daily_log_page_widgets.dart
│   ├── settings_page_widgets.dart
│   ├── create_post_page_widgets.dart
│   ├── custom_fab.dart            # Floating action button
│   ├── user_info_widget.dart
│   ├── points_widget.dart
│   ├── footer.dart
│   ├── about_us_page.dart
│   ├── privacy_policy.dart
│   └── terms_of_service.dart
│
├── firebase_options.dart          # Generated Firebase config
└── main.dart                      # App entry point

android/
├── app/
│   ├── build.gradle.kts          # Android build config
│   ├── google-services.json      # Firebase Android config
│   └── src/main/kotlin/com/ecocue/health/MainActivity.kt
└── key.properties                 # Signing config (gitignored)

ios/
├── Runner/
│   ├── Info.plist                # iOS app config
│   ├── Runner.entitlements       # iOS capabilities
│   └── GoogleService-Info.plist  # Firebase iOS config
└── Podfile                        # iOS dependencies

assets/
├── fonts/
│   ├── Lexend-VariableFont_wght.ttf
│   ├── Manrope-VariableFont_wght.ttf
│   └── Raleway-*.ttf
└── images/
    └── icon.png                   # App icon source
```

---

## Authentication System

### Overview
EcoCue uses a **dual-token authentication system** combining Firebase Authentication with a custom JWT backend.

### Authentication Flow

#### 1. Email/Password Registration
```
User enters email/password → Firebase Auth creates account → 
Backend receives Firebase ID token → Backend creates user profile → 
Returns JWT access/refresh tokens → Stored in SharedPreferences
```

**Key Files:**
- `lib/screens/email_signup_page.dart` - Email input form
- `lib/screens/register_page.dart` - Profile completion (name, age, gender, country)
- `lib/services/token_manager.dart:signUpWithEmail()` - Firebase signup
- Backend: `POST /api/auth/signup`

#### 2. Email/Password Sign-In
```
User enters credentials → Firebase Auth validates → 
Gets Firebase ID token → Sends to backend → 
Backend validates & returns JWT tokens
```

**Key Files:**
- `lib/screens/sign_in_page.dart`
- `lib/services/token_manager.dart:signInWithEmail()`
- Backend: `POST /api/auth/email-login`

#### 3. Google Sign-In (Currently Disabled in UI)
**Note**: Google Sign-In button is commented out in `sign_up_page.dart` (lines 54-55) but the implementation remains functional.

```
User taps Google button → GoogleSignIn.authenticate() → 
Gets Google ID token → Sends to Firebase → Gets Firebase user → 
Sends to backend → Backend validates & returns JWT → 
If first-time user → Redirect to profile setup
```

**Key Files:**
- `lib/widgets/sign_up_page_widgets.dart` - `ContinueWithGoogleButton` (commented out)
- `lib/services/token_manager.dart:signInWithGoogle()`
- `lib/screens/register_page_via_google.dart` - Profile completion for Google users

**Configuration Required:**
- Firebase Console: Add SHA-1 certificates (debug & release)
- `android/app/google-services.json`: OAuth client configurations
- Google Sign-In currently signs out before authenticating to clear cached credentials

#### 4. Apple Sign-In
```
User taps Apple button → Sign in with Apple flow → 
Gets Apple credential → Creates Firebase user → 
Backend receives Firebase token → Returns JWT
```

**Key Files:**
- iOS setup in `Info.plist` and entitlements
- Uses `sign_in_with_apple` package

### Token Management

#### Token Storage (SharedPreferences)
```dart
_accessTokenKey = 'access_token'      // JWT access token (short-lived)
_refreshTokenKey = 'refresh_token'    // JWT refresh token (long-lived)
_userDataKey = 'user_data'            // User profile JSON
_expiresAtKey = 'expires_at'          // Token expiration timestamp
_loginMethodKey = 'login_method'      // 'email' | 'google' | 'apple'
```

#### Token Refresh Flow
```
API request fails with 401 → TokenManager.refreshAccessToken() →
POST /api/auth/refresh with refresh token →
Gets new access token → Retries original request
```

**Implementation**: `lib/services/token_manager.dart:getValidAccessToken()`

#### Token Validation
- Access tokens expire after 1 hour
- Refresh tokens expire after 30 days
- On app launch, `TokenManager.validateToken()` checks token validity
- Invalid tokens trigger logout and redirect to welcome page

### Auth State Management

**Provider**: `lib/services/auth_provider_for_screen.dart`
```dart
class AuthProvider extends ChangeNotifier {
  bool _isSignedIn = false;
  
  void signIn() {
    _isSignedIn = true;
    notifyListeners();  // Triggers UI rebuild
  }
  
  void signOut() {
    _isSignedIn = false;
    notifyListeners();
  }
}
```

**Usage in Router**: `lib/app/router.dart`
```dart
GoRouter(
  refreshListenable: authProvider,  // Router rebuilds on auth changes
  redirect: (context, state) {
    final isSignedIn = authProvider.isSignedIn;
    // Redirect logic for protected routes
  }
)
```

### Logout Flow
```
User taps logout → TokenManager.logout() →
Clears SharedPreferences → Signs out from Firebase →
Signs out from Google (if applicable) →
AuthProvider.signOut() → Router redirects to /welcome
```

**Implementation**: `lib/services/token_manager.dart:logout()`

---

## Core Features

### 1. Dashboard (Home Screen)

**File**: `lib/screens/main_screens/dashboard_page.dart`

#### Components
- **Welcome Header**: Displays user's name and current date
- **Daily Tip**: AI-generated eco-friendly tip from backend
- **Weekly Summary**: 
  - Weekly points earned
  - Step count (from pedometer)
  - Posts created
  - Challenges completed
  - Progress bar showing weekly goal
- **Daily Activity Buttons**:
  - Daily Log (quick access to step tracking)
  - Daily Challenge (redirects to challenges page)

#### Data Sources
- User profile: `GET /api/profile`
- Weekly summary: `GET /api/summary/weekly`
- Daily tip: `GET /api/ai/tip`
- Step count: Pedometer package + local state

#### Key Dependencies
```dart
import 'package:pedometer/pedometer.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/constants/globals.dart';  // globalStepCount
```

### 2. Daily Log Page

**File**: `lib/screens/helper_screens/daily_log_page.dart`

#### Functionality
- Real-time step counting using device pedometer
- Manual step count input
- Activity duration tracking
- Transportation method selection (walking, cycling, public transport, etc.)
- Carbon footprint calculation based on activity
- Daily progress visualization
- Saves daily activity data to backend

#### Step Tracking Flow
```
App launches → Pedometer.stepCountStream →
Updates globalStepCount → Displayed in UI →
User navigates to Daily Log → Shows current step count →
User can override with manual input → Calculates footprint →
Saves to backend: POST /api/daily-log
```

#### Carbon Calculation
Located in `lib/services/footprint_service.dart`:
```dart
class FootprintService {
  static double calculateFootprint({
    required int steps,
    required String transportMode,
    required double duration,
  }) {
    // CO2 emission factors per transport mode
    // Returns kg CO2 equivalent
  }
}
```

### 3. Track Page (Carbon Footprint Calculator)

**File**: `lib/screens/main_screens/track_page.dart`

#### Features
- Interactive survey for lifestyle assessment
- Categories:
  - Transportation (car, public transit, bike, walk)
  - Home energy usage
  - Diet preferences
  - Shopping habits
  - Travel frequency
- Real-time calculation
- Historical tracking with charts (fl_chart)
- Comparison with national/global averages
- Actionable recommendations

#### Survey Flow
```
User selects options → FootprintService.calculate() →
Displays result → POST /api/footprint/save →
Shows in history with trend chart
```

**Result Page**: `lib/screens/carbon_footprint_result_page.dart`

### 4. Daily Challenges

**File**: `lib/screens/main_screens/daily_challenge.dart`

#### Challenge System
- Daily rotating challenges from backend
- Categories: Energy, Water, Waste, Transportation, Diet
- Point rewards for completion
- Progress tracking
- Verification system (photo upload for some challenges)
- Streak tracking

#### Challenge Lifecycle
```
GET /api/challenges/daily → Display available challenges →
User accepts → POST /api/challenges/{id}/accept →
User completes → Submit proof (if required) →
POST /api/challenges/{id}/complete →
Awards points → Updates user profile
```

**Detail Screen**: `lib/screens/helper_screens/challenge_detail_screen.dart`

### 5. Community Feed

**File**: `lib/screens/main_screens/community_content_page.dart`

#### Features
- Infinite scroll feed
- Post types: Text, Image, Video
- Likes and comments
- User profiles (clickable)
- Post creation flow
- Content filtering (trending, recent, following)

#### Post Creation Flow
**File**: `lib/screens/create_post.dart`

```
User taps FAB → Opens post editor →
Selects media (image_picker) →
Adds caption → POST /api/posts/create →
Uploads image to Firebase Storage (if applicable) →
Returns to feed with new post
```

#### Post Service
**File**: `lib/services/post_service.dart`
```dart
class PostService {
  static Future<List<Post>> fetchPosts({int page = 1});
  static Future<Post> createPost({required String content, File? media});
  static Future<void> likePost(String postId);
  static Future<void> commentOnPost(String postId, String comment);
}
```

**Comments Page**: `lib/screens/helper_screens/comments_page.dart`

### 6. Settings & Profile

**File**: `lib/screens/main_screens/settings_page.dart`

#### Sections
- **Profile Management**
  - Edit profile (name, email, country, age, gender)
  - Profile picture upload
  - Account deletion
- **App Settings**
  - Theme toggle (light/dark mode)
  - Notification preferences
  - Language selection (future)
- **Information**
  - About Us
  - Privacy Policy
  - Terms of Service
  - Help & Feedback
- **Account Actions**
  - Reset carbon footprint survey
  - Logout

#### Profile Edit Flow
**File**: `lib/screens/edit_profile_page.dart`
```
User edits fields → Validates input →
PUT /api/profile/update →
Updates local SharedPreferences →
Shows success message
```

---

## Backend Integration

### Base Configuration

**File**: `lib/services/api_service.dart`

```dart
class ApiService {
  static const String baseUrl = 'https://bckn.bytespheredigital.com';
  
  static Future<http.Response?> makeAuthenticatedRequest({
    required String endpoint,
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    String? accessToken = await TokenManager.getValidAccessToken();
    
    Map<String, String> headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $accessToken',
    };
    
    // Makes request with automatic token refresh on 401
  }
}
```

### API Endpoints

#### Authentication
```
POST /api/auth/signup
  Body: { email, password, name, age, gender, country }
  Returns: { access_token, refresh_token, user }

POST /api/auth/email-login
  Body: { email, password }
  Returns: { access_token, refresh_token, user }

POST /api/auth/social-login
  Body: { idToken, provider, email, displayName }
  Returns: { access_token, refresh_token, user, isProfileComplete }

POST /api/auth/refresh
  Body: { refreshToken }
  Returns: { access_token }

POST /api/auth/validate-token
  Headers: Authorization: Bearer {token}
  Returns: { valid: boolean, user }

POST /api/auth/forgot-password
  Body: { email }

POST /api/auth/reset-password
  Body: { resetToken, newPassword }
```

#### User Profile
```
GET /api/profile
  Returns: { uid, name, email, country, age, gender, points, level, profilePicture, referralCode, emailVerified, profileComplete }

PUT /api/profile/update
  Body: { name?, email?, country?, age?, gender?, profilePicture? }

DELETE /api/profile/delete
```

#### Dashboard & Summary
```
GET /api/summary/weekly
  Returns: { 
    points: number,
    steps: number,
    postsCreated: number,
    challengesCompleted: number,
    weeklyGoal: number,
    currentProgress: number
  }

GET /api/ai/tip
  Returns: { tip: string, category: string, id: string }
```

#### Daily Log
```
POST /api/daily-log
  Body: {
    date: string,
    steps: number,
    transportMode: string,
    duration: number,
    carbonFootprint: number
  }

GET /api/daily-log/history?startDate=&endDate=
  Returns: [{ date, steps, footprint, ... }]
```

#### Carbon Footprint
```
POST /api/footprint/save
  Body: {
    transportation: object,
    energy: object,
    diet: object,
    shopping: object,
    totalFootprint: number
  }

GET /api/footprint/history
  Returns: [{ date, totalFootprint, breakdown }]
```

#### Challenges
```
GET /api/challenges/daily
  Returns: [{ id, title, description, category, points, proofRequired, deadline }]

POST /api/challenges/{id}/accept

POST /api/challenges/{id}/complete
  Body: { proofUrl? }

GET /api/challenges/my-challenges
  Returns: { active: [], completed: [] }
```

#### Community Posts
```
GET /api/posts?page=1&limit=20
  Returns: { posts: [], totalPages, currentPage }

POST /api/posts/create
  Body: { content, mediaUrl?, mediaType? }

POST /api/posts/{id}/like

POST /api/posts/{id}/comment
  Body: { comment }

GET /api/posts/{id}/comments
```

#### Notifications
```
POST /api/notifications/register-device
  Body: { fcmToken, platform }

GET /api/notifications
  Returns: [{ id, title, body, data, read, timestamp }]

PUT /api/notifications/{id}/read
```

### Error Handling

```dart
try {
  final response = await ApiService.makeAuthenticatedRequest(
    endpoint: '/api/profile',
  );
  
  if (response == null) {
    // Token refresh failed, user logged out
    return;
  }
  
  if (response.statusCode == 200) {
    // Success
  } else if (response.statusCode == 401) {
    // Handled automatically by ApiService
  } else {
    // Handle other errors
  }
} catch (e) {
  print('Network error: $e');
}
```

---

## State Management

### Provider Setup

**File**: `lib/app/app.dart`

```dart
class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        // Additional providers
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp.router(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            routerConfig: AppRouter.createRouter(
              Provider.of<AuthProvider>(context, listen: false)
            ),
          );
        },
      ),
    );
  }
}
```

### AuthProvider

**File**: `lib/services/auth_provider_for_screen.dart`

```dart
class AuthProvider extends ChangeNotifier {
  bool _isSignedIn = false;

  bool get isSignedIn => _isSignedIn;

  Future<void> checkAuthStatus() async {
    _isSignedIn = await TokenManager.validateToken();
    notifyListeners();
  }

  void signIn() {
    _isSignedIn = true;
    notifyListeners();
  }

  void signOut() {
    _isSignedIn = false;
    notifyListeners();
  }
}
```

### Theme Provider

**File**: `lib/core/provider/theme_provider.dart`

```dart
class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.light 
      ? ThemeMode.dark 
      : ThemeMode.light;
    notifyListeners();
  }
}
```

### Global State

**File**: `lib/constants/globals.dart`

```dart
library globals;

int? globalStepCount = 0;  // Shared step count across app
```

**Usage**:
```dart
import 'package:ecohealth/constants/globals.dart' as globals;

// Update
globals.globalStepCount = newStepCount;

// Read
int steps = globals.globalStepCount ?? 0;
```

---

## Navigation System

### GoRouter Configuration

**File**: `lib/app/router.dart`

#### Route Protection
```dart
GoRouter(
  refreshListenable: authProvider,  // Listens for auth changes
  initialLocation: '/welcome',      // Always start here
  redirect: (context, state) {
    final isSignedIn = authProvider.isSignedIn;
    final location = state.matchedLocation;

    // Public routes accessible without auth
    final publicRoutes = {
      '/welcome', '/onboarding', '/signup', '/sign-in-page',
      '/register', '/register-google', '/email-verification',
      '/survey', '/forgot-password', '/reset-password',
      '/privacy-policy', '/terms-of-service',
    };

    // Survey with force parameter always allowed (for reset)
    if (location == '/survey' && 
        state.uri.queryParameters['force'] == 'true') {
      return null;
    }

    // Redirect logged-in users from welcome to dashboard
    if (isSignedIn && location == '/welcome') {
      return '/dashboard';
    }

    // Block unauthenticated access to protected routes
    if (!isSignedIn && !publicRoutes.contains(location)) {
      return '/welcome';
    }

    return null;  // Allow navigation
  },
  routes: [...]
);
```

#### Shell Route (Bottom Navigation)

```dart
ShellRoute(
  builder: (context, state, child) {
    return MainNavigation(child: child);
  },
  routes: [
    GoRoute(path: '/dashboard', ...),
    GoRoute(path: '/daily-log-nav', ...),
    GoRoute(path: '/challenges', ...),
    GoRoute(path: '/track', ...),
    GoRoute(path: '/community', ...),
    GoRoute(path: '/settings', ...),
  ],
)
```

**Main Navigation**: `lib/screens/helper_screens/main_navigation.dart`
- Wraps main screens with BottomNavigationBar
- Manages active tab state
- Custom FAB for quick post creation

#### Standalone Routes

```dart
GoRoute(
  path: '/welcome',
  builder: (context, state) => const WelcomePage(),
),
GoRoute(
  path: '/onboarding',
  builder: (context, state) => const OnboardingPage(),
),
GoRoute(
  path: '/signup',
  builder: (context, state) => const SignUpPage(),
),
// ... more routes
```

#### Parameterized Routes

```dart
GoRoute(
  path: '/challenge-detail/:id',
  builder: (context, state) {
    final challengeId = state.pathParameters['id']!;
    return ChallengeDetailScreen(challengeId: challengeId);
  },
),
GoRoute(
  path: '/comments/:postId',
  builder: (context, state) {
    final postId = state.pathParameters['postId']!;
    return CommentsPage(postId: postId);
  },
),
```

#### Query Parameters

```dart
GoRoute(
  path: '/survey',
  builder: (context, state) {
    final force = state.uri.queryParameters['force'] == 'true';
    return SurveyPage(force: force);
  },
),
```

#### Route with Extra Data

```dart
GoRoute(
  path: '/register-google',
  builder: (context, state) {
    final email = state.extra as String?;  // Email passed from Google signin
    return RegisterViaGooglePage(email: email);
  },
),
```

### Navigation Usage

```dart
// Basic navigation
context.go('/dashboard');

// With path parameter
context.go('/challenge-detail/$challengeId');

// With query parameters
context.go('/survey?force=true');

// With extra data
context.go('/register-google', extra: userEmail);

// Go back
context.pop();

// Replace current route
context.replace('/welcome');
```

---

## Firebase Configuration

### Firebase Project Details
- **Project ID**: ecocue-eb2d3
- **Project Number**: 1074589421259
- **Location**: us-central

### Services Enabled
1. **Authentication**
   - Email/Password
   - Google Sign-In
   - Apple Sign-In
2. **Cloud Messaging (FCM)**
   - Push notifications
3. **Firestore** (if used for real-time data)
4. **Storage** (for user-uploaded media)

### Android Configuration

**File**: `android/app/google-services.json`

**Key Fields**:
```json
{
  "project_info": {
    "project_number": "1074589421259",
    "project_id": "ecocue-eb2d3"
  },
  "client": [
    {
      "client_info": {
        "android_client_info": {
          "package_name": "com.ecocue.health"
        }
      },
      "oauth_client": [
        // Debug SHA-1: EE:CF:CD:B2:38:9E:8B:A7:AD:6C:A6:53:2F:FD:3E:94:3A:F1:C9:41
        // Release SHA-1: 23:83:49:8B:FE:9E:6A:34:25:3E:05:5E:E8:31:7C:77:5A:9E:CA:79
      ]
    }
  ]
}
```

**Gradle Configuration**: `android/app/build.gradle.kts`
```kotlin
plugins {
    id("com.google.gms.google-services")  // Firebase plugin
}

android {
    namespace = "com.ecocue.health"
    compileSdk = 36
    defaultConfig {
        applicationId = "com.ecocue.health"
        minSdk = 26
        targetSdk = 35
    }
}
```

**Get SHA-1 Certificate**:
```bash
cd android
./gradlew signingReport | grep -A 2 "SHA1"
```

Output:
- Debug: `EE:CF:CD:B2:38:9E:8B:A7:AD:6C:A6:53:2F:FD:3E:94:3A:F1:C9:41`
- Release: `23:83:49:8B:FE:9E:6A:34:25:3E:05:5E:E8:31:7C:77:5A:9E:CA:79`

**Add to Firebase Console**:
1. Go to Project Settings → General
2. Under "Your apps" → Android app
3. Add SHA certificate fingerprints

### iOS Configuration

**File**: `ios/Runner/GoogleService-Info.plist`

**Info.plist Additions**:
```xml
<!-- Firebase Dynamic Links -->
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>com.googleusercontent.apps.1074589421259-...</string>
    </array>
  </dict>
</array>

<!-- App Transport Security -->
<key>NSAppTransportSecurity</key>
<dict>
  <key>NSAllowsArbitraryLoads</key>
  <true/>
</dict>

<!-- Export Compliance -->
<key>ITSAppUsesNonExemptEncryption</key>
<false/>
```

**Capabilities** (`Runner.entitlements`):
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <!-- Empty dict - HealthKit removed -->
</dict>
</plist>
```

**CocoaPods** (`ios/Podfile`):
```ruby
platform :ios, '15.0'

# Firebase & Google Sign-In pods auto-managed by Flutter
```

### Firebase Initialization

**File**: `lib/main.dart`
```dart
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(MyApp());
}
```

**File**: `lib/firebase_options.dart` (Auto-generated)
```dart
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('Platform not supported');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC...',
    appId: '1:1074589421259:android:...',
    messagingSenderId: '1074589421259',
    projectId: 'ecocue-eb2d3',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyD...',
    appId: '1:1074589421259:ios:...',
    messagingSenderId: '1074589421259',
    projectId: 'ecocue-eb2d3',
    iosBundleId: 'com.ecocue.health',
  );
}
```

### FCM Push Notifications

**File**: `lib/services/notification_service.dart`

```dart
class NotificationService {
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  static Future<void> initialize() async {
    // Request permission
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Get FCM token
    String? token = await _firebaseMessaging.getToken();
    print('FCM Token: $token');

    // Register token with backend
    await ApiService.makeAuthenticatedRequest(
      endpoint: '/api/notifications/register-device',
      method: 'POST',
      body: {'fcmToken': token, 'platform': Platform.operatingSystem},
    );

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Foreground notification: ${message.notification?.title}');
    });

    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  }
}

// Top-level function for background handling
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('Background message: ${message.messageId}');
}
```

**Call in main.dart**:
```dart
await NotificationService.initialize();
```

---

## Build & Deployment

### Prerequisites
- **Flutter SDK**: 3.7.0+
- **Android Studio**: Arctic Fox or later
- **Xcode**: 15.0+ (macOS only)
- **Java**: 11+
- **CocoaPods**: 1.11+ (macOS only)

### Environment Setup

#### 1. Install Dependencies
```bash
flutter pub get
cd ios && pod install && cd ..
```

#### 2. Configure Signing

**Android**: `android/key.properties`
```properties
storePassword=YOUR_KEYSTORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=YOUR_KEY_ALIAS
storeFile=PATH_TO_KEYSTORE_FILE
```

**iOS**: Xcode → Runner → Signing & Capabilities
- Team: Select your Apple Developer team
- Bundle Identifier: com.ecocue.health

#### 3. Secrets Configuration

**File**: `lib/constants/global_secrets.dart` (gitignored)
```dart
class GlobalSecrets {
  static const String firebaseApiKey = 'AIzaSy...';
  static const String backendApiUrl = 'https://bckn.bytespheredigital.com';
  // Add other secrets as needed
}
```

### Build Commands

#### Development Builds
```bash
# Android Debug
flutter run --debug

# iOS Debug (requires macOS)
flutter run --debug -d ios

# Specific device
flutter devices  # List devices
flutter run -d <device-id>
```

#### Release Builds

**Android APK** (for testing):
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

**Android App Bundle** (for Play Store):
```bash
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab (32MB)
```

**iOS IPA** (for App Store):
```bash
flutter build ipa --release
# Output: build/ios/ipa/*.ipa (28.6MB)

# Or use Xcode Archive:
flutter build ios --release
open build/ios/archive/Runner.xcarchive
# In Xcode Organizer: Distribute App → App Store Connect → Upload
```

### Version Management

**File**: `pubspec.yaml`
```yaml
version: 3.2.1+12
#        ^     ^
#        |     └─ Build number (Android: versionCode, iOS: CFBundleVersion)
#        └─ Version name (Android: versionName, iOS: CFBundleShortVersionString)
```

**Update Version**:
1. Edit `pubspec.yaml`
2. Build with new version:
   ```bash
   flutter build appbundle --build-name=3.2.1 --build-number=12
   ```

### Deployment Targets

#### Google Play Store
1. **Build AAB**:
   ```bash
   flutter build appbundle --release
   ```

2. **Upload to Play Console**:
   - Go to [Google Play Console](https://play.google.com/console)
   - Select app → Production → Create new release
   - Upload `app-release.aab`
   - Add release notes
   - Review & rollout

**Current Version**: 3.2.1 (Build 12)

#### Apple App Store
1. **Build IPA**:
   ```bash
   flutter clean
   flutter build ipa --release
   ```

2. **Upload via Xcode Organizer**:
   ```bash
   open build/ios/archive/Runner.xcarchive
   ```
   - Distribute App → App Store Connect → Upload
   - Wait for processing (10-30 minutes)

3. **Or use Transporter**:
   - Open Transporter app
   - Drag `build/ios/ipa/*.ipa`
   - Sign in with Apple ID
   - Upload

4. **App Store Connect**:
   - Go to [App Store Connect](https://appstoreconnect.apple.com)
   - Select app → TestFlight or App Store
   - Submit for review

**Current Version**: 3.2.1 (Build 12)

**App Store Settings**:
- Display Name: EcoCue
- Bundle ID: com.ecocue.health
- Minimum iOS: 15.0
- Categories: Health & Fitness, Lifestyle
- Export Compliance: No encryption (ITSAppUsesNonExemptEncryption = false)

### Build Troubleshooting

#### Common Android Issues

**Gradle build fails**:
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter build appbundle
```

**Kotlin version warning**:
- Current: 1.8.22
- Update to: 2.1.0+ in `android/settings.gradle.kts`

**Missing google-services.json**:
- Download from Firebase Console
- Place in `android/app/google-services.json`

#### Common iOS Issues

**Pod install fails**:
```bash
cd ios
rm Podfile.lock
rm -rf Pods
pod install
cd ..
```

**Code signing error**:
- Open Xcode: `open ios/Runner.xcworkspace`
- Select Runner → Signing & Capabilities
- Choose team and ensure Bundle ID matches

**Archive too large**:
- iOS IPAs are typically 25-30MB
- Use `flutter build ios --release --obfuscate` to reduce size

### Clean Build
```bash
flutter clean
flutter pub get
cd ios && pod install && cd ..
flutter build appbundle --release  # Android
flutter build ipa --release         # iOS
```

---

## Development Guide

### Getting Started

#### 1. Clone Repository
```bash
git clone https://github.com/GithubAnant/ecohealth.git
cd ecohealth
```

#### 2. Install Flutter Dependencies
```bash
flutter pub get
```

#### 3. Configure Firebase
- Download `google-services.json` (Android) and `GoogleService-Info.plist` (iOS) from Firebase Console
- Place in respective directories
- Run `flutterfire configure` if needed

#### 4. Add Secrets
Create `lib/constants/global_secrets.dart`:
```dart
class GlobalSecrets {
  static const String firebaseApiKey = 'YOUR_FIREBASE_API_KEY';
  static const String backendApiUrl = 'https://bckn.bytespheredigital.com';
}
```

#### 5. Run App
```bash
flutter run
```

### Code Style & Best Practices

#### File Naming
- Screens: `snake_case.dart` (e.g., `dashboard_page.dart`)
- Widgets: `snake_case_widgets.dart` (e.g., `sign_up_page_widgets.dart`)
- Services: `snake_case_service.dart` (e.g., `api_service.dart`)
- Models: `snake_case_models.dart` (e.g., `ai_tip_models.dart`)

#### Import Ordering
```dart
// Dart imports
import 'dart:async';
import 'dart:convert';

// Package imports
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Project imports
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/widgets/custom_button.dart';
```

#### Widget Structure
```dart
class MyWidget extends StatelessWidget {
  final String title;
  final VoidCallback? onTap;

  const MyWidget({
    super.key,
    required this.title,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      child: Text(title),
    );
  }
}
```

#### State Management Pattern
```dart
class MyPage extends StatefulWidget {
  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // Fetch data
    } catch (e) {
      print('Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? CircularProgressIndicator()
          : YourContent(),
    );
  }
}
```

### Adding a New Screen

#### 1. Create Screen File
`lib/screens/my_new_screen.dart`:
```dart
import 'package:flutter/material.dart';

class MyNewScreen extends StatelessWidget {
  const MyNewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('My New Screen')),
      body: Center(child: Text('Content')),
    );
  }
}
```

#### 2. Add Route
`lib/app/router.dart`:
```dart
GoRoute(
  path: '/my-new-screen',
  builder: (context, state) => const MyNewScreen(),
),
```

#### 3. Navigate to Screen
```dart
context.go('/my-new-screen');
```

### Adding a New API Endpoint

#### 1. Add Method to Service
`lib/services/api_service.dart`:
```dart
static Future<Map<String, dynamic>?> getMyData() async {
  final response = await makeAuthenticatedRequest(
    endpoint: '/api/my-data',
    method: 'GET',
  );

  if (response != null && response.statusCode == 200) {
    return json.decode(response.body);
  }
  return null;
}
```

#### 2. Use in Screen
```dart
Future<void> _loadMyData() async {
  final data = await ApiService.getMyData();
  if (data != null) {
    setState(() {
      // Update UI
    });
  }
}
```

### Testing

#### Unit Tests
```bash
flutter test
```

#### Widget Tests
Create `test/widget_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:ecohealth/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(MyApp());
    expect(find.text('EcoCue'), findsOneWidget);
  });
}
```

#### Integration Tests
```bash
flutter drive --target=test_driver/app.dart
```

### Debugging

#### Enable Verbose Logging
`lib/services/api_service.dart`:
```dart
print('Request: $method $endpoint');
print('Headers: $headers');
print('Body: $body');
print('Response: ${response.statusCode} ${response.body}');
```

#### Debug Network Calls
Use Charles Proxy or Proxyman to intercept HTTP requests.

#### Firebase Debug View
```bash
# Android
adb shell setprop debug.firebase.analytics.app com.ecocue.health

# iOS
-FIRDebugEnabled
```

---

## Troubleshooting

### Authentication Issues

#### "Token expired" / "Invalid token"
**Solution**:
1. Clear app data/storage
2. Logout and login again
3. Check backend `/api/auth/refresh` endpoint
4. Verify Firebase token hasn't expired (check `TokenManager.getValidAccessToken()`)

#### "Account reauth failed" (Google Sign-In)
**Solution**:
1. Remove Google account from device settings
2. Re-add Google account
3. Clear app cache
4. Ensure SHA-1 certificates are registered in Firebase
5. Check `google-services.json` has correct OAuth clients

**Code Fix** (already implemented):
```dart
// Sign out before authenticating to clear cached credentials
await GoogleSignIn.instance.signOut();
await GoogleSignIn.instance.initialize();
final GoogleSignInAccount googleUser = await GoogleSignIn.instance.authenticate();
```

### Build Issues

#### "Execution failed for task ':app:processReleaseGoogleServices'"
**Solution**:
1. Verify `google-services.json` package name matches `applicationId`
2. Ensure file is valid JSON
3. Re-download from Firebase Console

#### "Pod install failed"
**Solution**:
```bash
cd ios
rm Podfile.lock
rm -rf Pods
pod deintegrate
pod setup
pod install
cd ..
```

#### "Kotlin version not supported"
**Solution**:
Edit `android/settings.gradle.kts`:
```kotlin
plugins {
    id("org.jetbrains.kotlin.android") version "2.1.0" apply false
}
```

### Runtime Issues

#### "No Internet Connection"
**Solution**:
- Check `connectivity_plus` permissions
- Verify backend URL is correct
- Test with Postman to confirm API is accessible

**Android Permissions** (`AndroidManifest.xml`):
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
```

#### "Pedometer not working"
**Solution**:
- Android: Check `ACTIVITY_RECOGNITION` permission
- iOS: Check `NSMotionUsageDescription` in Info.plist
- Ensure device has step counter hardware

#### "Push notifications not received"
**Solution**:
1. Check FCM token is registered: `NotificationService.initialize()`
2. Verify backend sends to correct token
3. Test with Firebase Console Test Message
4. Ensure app has notification permissions

### Network Issues

#### CORS Errors (Web)
**Solution**:
- Backend must include CORS headers
- Not applicable for mobile apps

#### SSL Certificate Issues
**Solution**:
```dart
// ONLY FOR DEVELOPMENT - DO NOT USE IN PRODUCTION
class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
  }
}

// In main.dart
HttpOverrides.global = MyHttpOverrides();
```

---

## Additional Resources

### Documentation Links
- [Flutter Documentation](https://docs.flutter.dev/)
- [GoRouter Documentation](https://pub.dev/packages/go_router)
- [Firebase for Flutter](https://firebase.google.com/docs/flutter/setup)
- [Provider Documentation](https://pub.dev/packages/provider)

### Backend API Documentation
- Base URL: https://bckn.bytespheredigital.com
- Swagger/OpenAPI docs (if available): /api/docs

### Contact & Support
- **Developer**: Anant Singhal
- **GitHub**: https://github.com/GithubAnant/ecohealth
- **Backend Team**: bytespheredigital.com

---

## Change Log

### Version 3.2.1 (Build 12) - November 28, 2025
- **BREAKING**: Google Sign-In button removed from UI (implementation intact)
- Updated app icon from `assets/images/icon.png`
- Fixed cached credential issues in Google Sign-In flow
- Added `signOut()` before `authenticate()` in Google Sign-In
- Improved token refresh mechanism
- Version incremented from 3.1.1 to 3.2.1

### Version 3.1.1 (Build 12) - November 26, 2025
- Updated Firebase project from ecohealth-9b82e to ecocue-eb2d3
- Updated bundle identifier from com.ececue.health to com.ecocue.health
- Added SHA-1 certificates for debug and release builds
- Updated `google-services.json` with new OAuth clients
- Fixed package name consistency across all files

### Version 3.0.1 (Build 11) - November 2025
- Removed Health package from iOS completely
- Added `ITSAppUsesNonExemptEncryption = false` to Info.plist
- Cleaned up Runner.entitlements (removed HealthKit)
- Prepared for App Store submission

### Version 1.0.1+11 - Initial Release
- Core feature implementation
- Authentication system
- Dashboard and tracking features
- Community feed
- Challenge system
- Initial Firebase setup

---

## License

Copyright © 2025 Anant Singhal. All rights reserved.

This application and its source code are proprietary. Unauthorized copying, distribution, or modification is prohibited without explicit written permission from the owner.

---

## Handover Checklist

### For New Developers

- [ ] Clone repository and verify it builds successfully
- [ ] Obtain Firebase credentials (`google-services.json`, `GoogleService-Info.plist`)
- [ ] Create `global_secrets.dart` with necessary API keys
- [ ] Set up Android signing with `key.properties`
- [ ] Configure iOS signing in Xcode with developer team
- [ ] Run `flutter pub get` and resolve dependencies
- [ ] Test authentication flows (email, Google, Apple)
- [ ] Review backend API endpoints and test with Postman
- [ ] Understand token management and refresh flow
- [ ] Familiarize with navigation system and route guards
- [ ] Test push notifications on real devices
- [ ] Build release versions for Android and iOS
- [ ] Review App Store Connect and Play Console listings

### Backend Integration Requirements

- Backend must handle JWT token refresh (`/api/auth/refresh`)
- All protected endpoints must validate Bearer token
- FCM tokens must be stored for push notifications
- User profile updates must reflect in `/api/profile`
- Carbon footprint calculations must match frontend logic
- Challenge system must award points correctly

### Deployment Requirements

- **Android**: Keystore file and passwords
- **iOS**: Apple Developer account with App Store Connect access
- **Firebase**: Console access with permissions
- **Backend**: Access to API server and logs

---
