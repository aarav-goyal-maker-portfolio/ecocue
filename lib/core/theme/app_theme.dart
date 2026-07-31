import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  // Light Theme
  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      extensions: const [EcoColors.light],
      primarySwatch: Colors.green,
      primaryColor: AppColors.lightSignUpWithEmailButtonColor,
      scaffoldBackgroundColor: AppColors.lightDashboardBackground,
      
      // App Bar Theme
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightDashboardBackground,
        foregroundColor: Colors.black,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        iconTheme: IconThemeData(color: Colors.black),
        titleTextStyle: TextStyle(
          color: Colors.black,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      
      // Card Theme
      cardTheme: const CardThemeData(
        color: AppColors.lightTrackCardBackground,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: AppColors.lightTrackCardBorder, width: 1),
        ),
      ),
      
      // Text Theme
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: Colors.black),
        displayMedium: TextStyle(color: Colors.black),
        displaySmall: TextStyle(color: Colors.black),
        headlineLarge: TextStyle(color: Colors.black),
        headlineMedium: TextStyle(color: Colors.black),
        headlineSmall: TextStyle(color: Colors.black),
        titleLarge: TextStyle(color: Colors.black),
        titleMedium: TextStyle(color: Colors.black),
        titleSmall: TextStyle(color: Colors.black),
        bodyLarge: TextStyle(color: Colors.black),
        bodyMedium: TextStyle(color: Colors.black),
        bodySmall: TextStyle(color: AppColors.lightProfileSubtitleText),
        labelLarge: TextStyle(color: Colors.black),
        labelMedium: TextStyle(color: Colors.black),
        labelSmall: TextStyle(color: Colors.black),
      ),
      
      // Input Decoration Theme
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightProfileTextFieldBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: AppColors.lightSignUpWithEmailButtonColor, width: 2),
        ),
      ),
      
      // Elevated Button Theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.lightSignUpWithEmailButtonColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      
      // Bottom Navigation Bar Theme
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.lightDashboardBackground,
        selectedItemColor: AppColors.lightSignUpWithEmailButtonColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
      ),
      
      // Progress Indicator Theme
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.lightDashboardProgressBarFg,
        linearTrackColor: AppColors.lightDashboardProgressBarBg,
      ),
      
      // Switch Theme
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.lightSwitchActiveColor;
          }
          return AppColors.lightSwitchInactiveColor;
        }),
      ),
      
      // Icon Theme
      iconTheme: const IconThemeData(
        color: Colors.black,
      ),
      
      // Divider Theme
      dividerTheme: const DividerThemeData(
        color: AppColors.lightTrackCardBorder,
        thickness: 1,
      ),
    );
  }
  
  // Dark Theme
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      extensions: const [EcoColors.dark],
      primarySwatch: Colors.green,
      primaryColor: AppColors.darkSignUpWithEmailButtonColor,
      scaffoldBackgroundColor: AppColors.darkDashboardBackground,
      
      // App Bar Theme
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkDashboardBackground,
        foregroundColor: Colors.white,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      
      // Card Theme
      cardTheme: const CardThemeData(
        color: AppColors.darkTrackCardBackground,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: AppColors.darkTrackCardBorder, width: 1),
        ),
      ),
      
      // Text Theme
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: Colors.white),
        displayMedium: TextStyle(color: Colors.white),
        displaySmall: TextStyle(color: Colors.white),
        headlineLarge: TextStyle(color: Colors.white),
        headlineMedium: TextStyle(color: Colors.white),
        headlineSmall: TextStyle(color: Colors.white),
        titleLarge: TextStyle(color: Colors.white),
        titleMedium: TextStyle(color: Colors.white),
        titleSmall: TextStyle(color: Colors.white),
        bodyLarge: TextStyle(color: Colors.white),
        bodyMedium: TextStyle(color: Colors.white),
        bodySmall: TextStyle(color: AppColors.darkProfileSubtitleText),
        labelLarge: TextStyle(color: Colors.white),
        labelMedium: TextStyle(color: Colors.white),
        labelSmall: TextStyle(color: Colors.white),
      ),
      
      // Input Decoration Theme
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkProfileTextFieldBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: AppColors.darkSignUpWithEmailButtonColor, width: 2),
        ),
      ),
      
      // Elevated Button Theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.darkSignUpWithEmailButtonColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      
      // Bottom Navigation Bar Theme
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.darkDashboardBackground,
        selectedItemColor: AppColors.darkSignUpWithEmailButtonColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
      ),
      
      // Progress Indicator Theme
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.darkDashboardProgressBarFg,
        linearTrackColor: AppColors.darkDashboardProgressBarBg,
      ),
      
      // Switch Theme
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.darkSwitchActiveColor;
          }
          return AppColors.darkSwitchInactiveColor;
        }),
      ),
      
      // Icon Theme
      iconTheme: const IconThemeData(
        color: Colors.white,
      ),
      
      // Divider Theme
      dividerTheme: const DividerThemeData(
        color: AppColors.darkTrackCardBorder,
        thickness: 1,
      ),
    );
  }
}

// Extension to get theme-aware colors
extension AppThemeExtension on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
  
  Color get activeNavIconColor => isDarkMode 
      ? AppColors.darkActiveNavIcon 
      : AppColors.lightActiveNavIcon;
  
  Color get challengeCardBackground => isDarkMode 
      ? AppColors.darkChallengeCardBackground 
      : AppColors.lightChallengeCardBackground;
  
  Color get challengeCardText => isDarkMode 
      ? AppColors.darkChallengeCardText 
      : AppColors.lightChallengeCardText;
  
  Color get communityPostContent => isDarkMode
      ? AppColors.darkCommunityPostContent
      : AppColors.lightCommunityPostContent;
  
  Color get continueWithSocialButtonColor => isDarkMode 
      ? AppColors.darkContinueWithSocialButtonColor 
      : AppColors.lightContinueWithSocialButtonColor;
  
  Color get continueWithSocialTextColor=> isDarkMode 
      ? AppColors.darkContinueWithSocialTextColor 
      : AppColors.lightContinueWithSocialTextColor;
  
  Color get dashboardBackground => isDarkMode 
      ? AppColors.darkDashboardBackground 
      : AppColors.lightDashboardBackground;
  
  Color get dashboardChartLine => isDarkMode 
      ? AppColors.darkDashboardChartLine 
      : AppColors.lightDashboardChartLine;
  
  Color get dashboardEcoTipCard => isDarkMode 
      ? AppColors.darkDashboardEcoTipCard 
      : AppColors.lightDashboardEcoTipCard;
  
  Color get dashboardEcoTipIconBg => isDarkMode 
      ? AppColors.darkDashboardEcoTipIconBg 
      : AppColors.lightDashboardEcoTipIconBg;
  
  Color get dashboardEcoTipText => isDarkMode 
      ? AppColors.darkDashboardEcoTipText 
      : AppColors.lightDashboardEcoTipText;
  
  Color get dashboardProgressBarBg => isDarkMode 
      ? AppColors.darkDashboardProgressBarBg 
      : AppColors.lightDashboardProgressBarBg;
  
  Color get dashboardProgressBarFg => isDarkMode 
      ? AppColors.darkDashboardProgressBarFg 
      : AppColors.lightDashboardProgressBarFg;
  
  Color get dashboardQuickAccessButton => isDarkMode 
      ? AppColors.darkDashboardQuickAccessButton 
      : AppColors.lightDashboardQuickAccessButton;
  
  Color get dropdownBgColor => isDarkMode 
      ? AppColors.darkDropdownBgColor 
      : AppColors.lightDropdownBgColor;
  
  Color get editButtonTextColor => isDarkMode 
      ? AppColors.darkEditButtonTextColor 
      : AppColors.lightEditButtonTextColor;
  
  Color get fieldFillColor => isDarkMode 
      ? AppColors.darkFieldFillColor 
      : AppColors.lightFieldFillColor;
  
  Color get footerColours => isDarkMode 
      ? AppColors.darkFooterColours 
      : AppColors.lightFooterColours;
  
  Color get signUpWithEmailButtonColor => isDarkMode 
      ? AppColors.darkSignUpWithEmailButtonColor 
      : AppColors.lightSignUpWithEmailButtonColor;
  
  Color get imageFallbackGradientColor1 => isDarkMode 
      ? AppColors.darkImageFallbackGradientColor1 
      : AppColors.lightImageFallbackGradientColor1;
  
  Color get imageFallbackGradientColor2 => isDarkMode 
      ? AppColors.darkImageFallbackGradientColor2 
      : AppColors.lightImageFallbackGradientColor2;
  
  Color get imageFallbackGradientColor3 => isDarkMode 
      ? AppColors.darkImageFallbackGradientColor3 
      : const Color.fromARGB(255, 74, 124, 62);
  
  Color get logOutButtonTextColor => isDarkMode 
      ? AppColors.darkLogOutButtonTextColor 
      : AppColors.lightLogOutButtonTextColor;
  
  Color get nextButtonColor => isDarkMode 
      ? AppColors.darkNextButtonColor 
      : AppColors.lightNextButtonColor;
  
  Color get postButtonsColors => isDarkMode 
      ? AppColors.darkPostButtonsColors 
      : AppColors.lightPostButtonsColors;
  
  Color get postLikedColor => isDarkMode 
      ? AppColors.darkPostLikedColor 
      : AppColors.lightPostLikedColor;
  
  Color get profileAvatarBackground => isDarkMode 
      ? AppColors.darkProfileAvatarBackground 
      : AppColors.lightProfileAvatarBackground;
  
  Color get profileSubtitleText => isDarkMode 
      ? AppColors.darkProfileSubtitleText 
      : AppColors.lightProfileSubtitleText;
  
  Color get profileTextFieldBackground => isDarkMode 
      ? AppColors.darkProfileTextFieldBackground 
      : AppColors.lightProfileTextFieldBackground;
  
  Color get progressBarColor => isDarkMode 
      ? AppColors.darkProgressBarColor 
      : AppColors.lightProgressBarColor;
  
  Color get registerAndGoogleButtonColor => isDarkMode 
      ? AppColors.darkRegisterAndGoogleButtonColor 
      : AppColors.lightRegisterAndGoogleButtonColor;
  
  Color get selectedOptionRingPageGraphColor => isDarkMode 
      ? AppColors.darkOptionRingSelectedColor 
      : AppColors.lightOptionRingSelectedColor;
  
  Color get signUpTextHeader => isDarkMode 
      ? AppColors.darkSignUpHeader 
      : AppColors.lightSignUpHeader;
  
  Color get skipButtonColor => isDarkMode 
      ? AppColors.darkSkipButtonColor 
      : AppColors.lightSkipButtonColor;
  
  Color get startButtonChallengesPage => isDarkMode 
      ? AppColors.darkStartButtonChallengesPage 
      : AppColors.lightStartButtonChallengesPage;
  
  Color get successGreen => isDarkMode 
      ? AppColors.darkSuccessGreen 
      : AppColors.lightSuccessGreen;
  
  Color get switchActiveColor => isDarkMode 
      ? AppColors.darkSwitchActiveColor 
      : AppColors.lightSwitchActiveColor;
  
  Color get switchInactiveColor => isDarkMode 
      ? AppColors.darkSwitchInactiveColor 
      : AppColors.lightSwitchInactiveColor;
  
  Color get textFieldDarkerBg => isDarkMode 
      ? AppColors.darkTextFieldDarkerBg 
      : AppColors.lightTextFieldDarkerBg;
  
  Color get textFieldLighterBg => isDarkMode 
      ? AppColors.darkTextFieldLighterBg 
      : AppColors.lightTextFieldLighterBg;
  
  Color get trackActionIconBg => isDarkMode 
      ? AppColors.darkTrackActionIconBg 
      : AppColors.lightTrackActionIconBg;
  
  Color get trackCardBackground => isDarkMode 
      ? AppColors.darkTrackCardBackground 
      : AppColors.lightTrackCardBackground;
  
  Color get trackCardBorder => isDarkMode 
      ? AppColors.darkTrackCardBorder 
      : AppColors.lightTrackCardBorder;
  
  Color get trackPageGraphColor => isDarkMode 
      ? AppColors.darkTrackPageGraphColor 
      : AppColors.lightTrackPageGraphColor;
  
  Color get unselectedOptionRingPageGraphColor => isDarkMode 
      ? AppColors.darkOptionRingNotSelectedColor 
      : AppColors.lightOptionRingNotSelectedColor;

  Color get dailyLogTextField => isDarkMode 
      ? AppColors.darkDailyLogTextField 
      : AppColors.lightDailyLogTextField;
  
  Color get tabBarColors => isDarkMode 
      ? Color(0xFF2B3630) 
      : Color(0xFFD6E3DE);
  
  Color get tabBarInactiveColor => isDarkMode 
      ? Color(0xFFD6E3DE) 
      : Color(0xFF2B3630);

  
  Color get bgColor => isDarkMode
      ? Colors.green.withAlpha(51)                // DARK
      : Colors.green.withAlpha(38);              // LIGHT

  Color get borderColor => isDarkMode
      ? Colors.white.withAlpha(76)                // DARK
      : Colors.black.withAlpha(20);              // LIGHT

  Color get shadowColor => isDarkMode
      ? Colors.greenAccent.withAlpha(51)          // DARK
      : Colors.green.withAlpha(38);              // LIGHT

  Color get iconColor => isDarkMode
      ? Colors.white                                 // DARK
      : Colors.green.shade700;                       // LIGHT

  Color get textColor => isDarkMode
      ? Colors.white                                 // DARK
      : Colors.green.shade800;                       // LIGHT

  Color get textFieldRegisterPage => isDarkMode
      ? AppColors.darkTextFieldRegisterPage
      : AppColors.lightTextFieldRegisterPage;

  Color get textFieldRegisterPageBorderColor => isDarkMode
      ? AppColors.darkTextFieldRegisterPageBorder
      : AppColors.lightTextFieldRegisterPageBorder;

  // EcoPoints Colors
  Color get ecoPointsGold => isDarkMode
      ? AppColors.darkEcoPointsGold
      : AppColors.lightEcoPointsGold;

  Color get ecoPointsGradientStart => isDarkMode
      ? AppColors.darkEcoPointsGradientStart
      : AppColors.lightEcoPointsGradientStart;

  Color get ecoPointsGradientEnd => isDarkMode
      ? AppColors.darkEcoPointsGradientEnd
      : AppColors.lightEcoPointsGradientEnd;

  Color get ecoPointsGlow => isDarkMode
      ? AppColors.darkEcoPointsGlow
      : AppColors.lightEcoPointsGlow;

  Color get ecoPointsPositive => isDarkMode
      ? AppColors.darkEcoPointsPositive
      : AppColors.lightEcoPointsPositive;

  Color get ecoPointsNegative => isDarkMode
      ? AppColors.darkEcoPointsNegative
      : AppColors.lightEcoPointsNegative;

  // Welcome Page Colors (same for both themes)
  Color get welcomeGradientStart => AppColors.welcomeGradientStart;
  Color get welcomeGradientEnd => AppColors.welcomeGradientEnd;
  Color get welcomeSubtitleText => AppColors.welcomeSubtitleText;
  Color get welcomeGetStartedButtonBg => AppColors.welcomeGetStartedButtonBg;
}