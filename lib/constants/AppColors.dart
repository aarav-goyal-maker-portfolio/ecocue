import 'package:flutter/material.dart';

class AppColors {
  // Light Theme Colors (lighter/inverted versions of your dark theme)
  static const Color lightSignUpWithEmailButtonColor = Color(0xFF4CAF50); // Slightly lighter green
  static const Color lightContinueWithSocialButtonColor = Color(0xFF8BC34A); // Much lighter green
  static const Color lightContinueWithSocialTextColor = Color(0xFF000000); // Much lighter green
  static const Color lightTextFieldDarkerBg = Color(0xFFF1F8EC); // Very light green tint
  static const Color lightTextFieldLighterBg = Color(0xFFF5F9F2); // Even lighter green tint
  static const Color lightRegisterAndGoogleButtonColor = Color(0xFF4CAF50);
  static const Color lightDropdownBgColor = Color(0xFFF0F7EC);
  static const Color lightSkipButtonColor = Color(0xFFB8D4C6); // Light teal
  static const Color lightNextButtonColor = Color(0xFF2B4724); // Dark green for contrast
  static const Color lightProgressBarColor = Color(0xFF4CAF50);
  static const Color lightSwitchActiveColor = Color(0xFF4CAF50);
  static const Color lightSwitchInactiveColor = Color(0xFFE0E0E0); // Light gray
  static const Color lightEditButtonTextColor = Color(0xFF2B4724); // Dark green
  static const Color lightLogOutButtonTextColor = Color(0xFF2B4724);
  static const Color lightFooterColours = Color(0xFF9EC794);
  static const Color lightImageFallbackGradientColor1 = Color(0xFFB8D4C6);
  static const Color lightImageFallbackGradientColor2 = Color(0xFFC8E6C9);
  static const Color lightImageFallbackGradientColor3 = Color(0xFF8BC34A);
  static const Color lightStartButtonChallengesPage = Color(0xFF2E7D32); // Dark green for visibility
  static const Color lightPostLikedColor = Color(0xFFFA4A38); // Keep same red
  static const Color lightPostButtonsColors = Color(0xFFB8D4C6);
  static const Color lightChallengeCardText = Color(0xFF2B4724); // Dark green for readability
  static const Color lightChallengeCardBackground = Color(0xFFFFFFFF); // White background
  static const Color lightDashboardBackground = Color(0xFFF5F5F5); // Off-white
  static const Color lightDashboardProgressBarBg = Color(0xFFE8F5E8);
  static const Color lightDashboardProgressBarFg = Color(0xFF4CAF50);
  static const Color lightDashboardChartLine = Color(0xFF4F967A);
  static const Color lightDashboardEcoTipText = Color(0xFF154008); // Dark green for contrast
  static const Color lightDashboardEcoTipCard = Color(0xFFFFFFFF);
  static const Color lightDashboardEcoTipIconBg = Color(0xFF4F967A);
  static const Color lightDashboardQuickAccessButton = Color(0xFF4CAF50);
  static const Color lightTrackCardBackground = Color(0xFFFFFFFF);
  static const Color lightTrackCardBorder = Color(0xFFE0E0E0);
  static const Color lightTrackActionIconBg = Color(0xFF8BC34A);
  static const Color lightProfileAvatarBackground = Color(0xFFD4A574); // Keep same tan
  static const Color lightProfileSubtitleText = Color(0xFF666666);
  static const Color lightProfileTextFieldBackground = Color(0xFFF5F9F2);
  static const Color lightSuccessGreen = Color(0xFF4CAF50);
  static const Color lightSignUpHeader = Color(0xFF2B4724);
  static const Color lightActiveNavIcon = Color(0xFF406633);
  // Post text on light cards must be dark (was 0xFFFFFFFF — see dark variant).
  static const Color lightCommunityPostContent = Color(0xFF1A1A1A);
  static const Color lightTrackPageGraphColor = Color(0xFF2B4724);
  static const Color lightOptionRingNotSelectedColor = Color(0xFF1FD48B);
  static const Color lightOptionRingSelectedColor = Color(0xFF3A886E);
  static const Color lightFieldFillColor = Color(0xFFE6ECEA);
  static const Color lightDailyLogTextField = Color(0xFFD6E3DE);
  static const Color lightTextFieldRegisterPage = Color(0xFF9EC794);
  static const Color lightTextFieldRegisterPageBorder = Color(0xFFFFFFFF);

  // EcoPoints Colors - Light Theme
  static const Color lightEcoPointsGold = Color(0xFFFFD700);
  static const Color lightEcoPointsGradientStart = Color(0xFFE8F5E9);
  static const Color lightEcoPointsGradientEnd = Color(0xFFFFFFFF);
  static const Color lightEcoPointsGlow = Color(0xFF4CAF50);
  static const Color lightEcoPointsPositive = Color(0xFF2E7D32);
  static const Color lightEcoPointsNegative = Color(0xFFD32F2F);

  // Leaderboard Colors - Same for both themes (metallic colors)
  static const Color leaderboardGold = Color(0xFFFFD700);
  static const Color leaderboardSilver = Color(0xFFC0C0C0);
  static const Color leaderboardBronze = Color(0xFFCD7F32);




  // Dark Theme Colors (your existing colors)
  static const Color darkSignUpWithEmailButtonColor = Color(0xFF3BB814);
  static const Color darkContinueWithSocialButtonColor = Color(0xFF2B4724);
  static const Color darkContinueWithSocialTextColor = Color(0xFFFFFFFF); // Much lighter green
  static const Color darkTextFieldDarkerBg = Color(0xFF91CA7B);
  static const Color darkTextFieldLighterBg = Color(0xFF9EC794);
  static const Color darkRegisterAndGoogleButtonColor = Color(0xFF3BA130);
  static const Color darkDropdownBgColor = Color(0xFF96CA82);
  static const Color darkSkipButtonColor = Color(0xFF5C8A78);
  static const Color darkNextButtonColor = Color(0xFFC4EBDE);
  static const Color darkProgressBarColor = Color(0xFF5C8A78);
  static const Color darkSwitchActiveColor = Color(0xFF4A8A3A);
  static const Color darkSwitchInactiveColor = Color.fromARGB(255, 201, 210, 203);
  static const Color darkEditButtonTextColor = Colors.white;
  static const Color darkLogOutButtonTextColor = Color(0xFF1F651A);
  static const Color darkFooterColours = Color(0xFF8BC34A);
  static const Color darkImageFallbackGradientColor1 = Color(0xFF5E8778);
  static const Color darkImageFallbackGradientColor2 = Color(0xFF7FB8A3);
  static const Color darkImageFallbackGradientColor3 = Color(0xFF2B4724);
  static const Color darkStartButtonChallengesPage = Color(0xFF3BB814);
  static const Color darkPostLikedColor = Color(0xFFFA4A38);
  static const Color darkPostButtonsColors = Color(0xFF5E8778);
  static const Color darkChallengeCardText = Color(0xFF9EC794);
  static const Color darkChallengeCardBackground = Color(0xFF000000);
  static const Color darkDashboardBackground = Color(0xFF000000);
  static const Color darkDashboardProgressBarBg = Color(0xFF406633);
  static const Color darkDashboardProgressBarFg = Color(0xFF3BB814);
  static const Color darkDashboardChartLine = Color(0xFF4F967A);
  static const Color darkDashboardEcoTipText = Color(0xFF9EC794);
  static const Color darkDashboardEcoTipCard = Color.fromARGB(255, 0, 0, 0);
  static const Color darkDashboardEcoTipIconBg = Color(0xFF4F967A);
  static const Color darkDashboardQuickAccessButton = Color(0xFF3BB814);
  static const Color darkTrackCardBackground = Color(0xFF1A1A1A);
  static const Color darkTrackCardBorder = Color(0xFF333333);
  static const Color darkTrackActionIconBg = Color(0xFF2B4724);
  static const Color darkProfileAvatarBackground = Color(0xFFD4A574);
  static const Color darkProfileSubtitleText = Color(0xFF9EBAAB);
  // Dark-theme text fields need a dark fill: this was a light mint (0xFFE8F2ED)
  // under white text — invisible input in every themed TextField (D2).
  static const Color darkProfileTextFieldBackground = Color(0xFF2B3630);
  static const Color darkSuccessGreen = Color(0xFF3BA130);
  static const Color darkSignUpHeader = Color(0xFFFFFFFF);
  static const Color darkActiveNavIcon = Color(0xFFFFFFFF);
  // Post text on dark cards must be light. This was 0xFF000000 with an
  // inverted theme getter compensating — both are now corrected.
  static const Color darkCommunityPostContent = Color(0xFFFFFFFF);
  static const Color darkTrackPageGraphColor = Color(0xFF64AE50);
  static const Color darkOptionRingNotSelectedColor = Color(0xFFD6E3DE);
  static const Color darkOptionRingSelectedColor = Color(0xFFC4EBDE);
  // Was pure white under white text — invisible composer input in dark (D2).
  static const Color darkFieldFillColor = Color(0xFF2B3630);
  static const Color darkDailyLogTextField = Color(0xFF2B3630);
  static const Color darkTextFieldRegisterPage = Color(0xFF0B1210);
  static const Color darkTextFieldRegisterPageBorder = Color(0xFF26302C);

  // EcoPoints Colors - Dark Theme
  static const Color darkEcoPointsGold = Color(0xFFFFD700);
  static const Color darkEcoPointsGradientStart = Color(0xFF1A3A1A);
  static const Color darkEcoPointsGradientEnd = Color(0xFF2B4724);
  static const Color darkEcoPointsGlow = Color(0xFF3BB814);
  static const Color darkEcoPointsPositive = Color(0xFF4CAF50);
  static const Color darkEcoPointsNegative = Color(0xFFEF5350);





  // Welcome Page Colors (same for both themes)
  static const Color welcomeGradientStart = Color.fromARGB(77, 0, 0, 0);
  static const Color welcomeGradientEnd = Color.fromARGB(128, 0, 0, 0);
  static const Color welcomeSubtitleText = Color.fromARGB(255, 255, 255, 255);
  static const Color welcomeGetStartedButtonBg = Color.fromARGB(179, 255, 255, 255);

  // Backward compatibility - these will be removed later
  static const Color signUpWithEmailButtonColor = Color(0xFF3BB814);
  static const Color continueWithSocialButtonColor = Color(0xFF2B4724);
  static const Color textFieldDarkerBg = Color(0xFF91CA7B);
  static const Color textFieldLighterBg = Color(0xFF9EC794);
  static const Color registerAndGoogleButtonColor = Color(0xFF3BA130);
  static const Color dropdownBgColor = Color(0xFF96CA82);
  static const Color skipButtonColor = Color(0xFF5C8A78);
  static const Color nextButtonColor = Color(0xFFC4EBDE);
  static const Color progressBarColor = Color(0xFF5C8A78);
  static const Color switchActiveColor = Color(0xFF4A8A3A);
  static const Color switchInactiveColor = Color(0xFF91CA7B);
  static const Color logOutButtonTextColor = Color(0xFF1F651A);
  static const Color footerColours = Color(0xFF8BC34A);
  static const Color imageFallbackGradientColor1 = Color(0xFF5E8778);
  static const Color imageFallbackGradientColor2 = Color(0xFF7FB8A3);
  static const Color imageFallbackGradientColor3 = Color(0xFF2B4724);
  static const Color startButtonChallengesPage = Color(0xFF3BB814);
  static const Color postLikedColor = Color(0xFFFA4A38);
  static const Color postButtonsColors = Color(0xFF5E8778);
  static const Color challengeCardText = Color(0xFF9EC794);
  static const Color challengeCardBackground = Color(0xFF000000);
  static const Color dashboardBackground = Color(0xFF000000);
  static const Color dashboardProgressBarBg = Color(0xFF406633);
  static const Color dashboardProgressBarFg = Color(0xFF3BB814);
  static const Color dashboardChartLine = Color(0xFF4F967A);
  static const Color dashboardEcoTipText = Color(0xFF9EC794);
  static const Color dashboardEcoTipCard = Color.fromARGB(255, 0, 0, 0);
  static const Color dashboardEcoTipIconBg = Color(0xFF4F967A);
  static const Color dashboardQuickAccessButton = Color(0xFF3BB814);
  static const Color trackCardBackground = Color(0xFF1A1A1A);
  static const Color trackCardBorder = Color(0xFF333333);
  static const Color trackActionIconBg = Color(0xFF2B4724);
  static const Color profileAvatarBackground = Color(0xFFD4A574);
  static const Color profileSubtitleText = Color(0xFF9EBAAB);
  static const Color profileTextFieldBackground = Color(0xFFE8F2ED);
  static const Color successGreen = Color(0xFF3BA130);
  static const Color hintTextFieldsColor = Color(0xFF2B4724);
}