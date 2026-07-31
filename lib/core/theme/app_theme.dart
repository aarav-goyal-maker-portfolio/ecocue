import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Both themes are built from the same [EcoColors] role tokens, so light and
/// dark can never diverge structurally again. Lexend is the app-wide type
/// family; the TextTheme below is the role ramp (Material-default sizes, so
/// adopting a themed style instead of an inline TextStyle changes no layout).
class AppTheme {
  static final ThemeData lightTheme =
      _buildTheme(EcoColors.light, Brightness.light);

  static final ThemeData darkTheme =
      _buildTheme(EcoColors.dark, Brightness.dark);

  static ThemeData _buildTheme(EcoColors eco, Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;

    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: eco.accent,
      brightness: brightness,
    ).copyWith(
      primary: eco.accent,
      onPrimary: eco.onAccent,
      secondary: eco.success,
      surface: eco.surface,
      onSurface: eco.textBody,
      error: eco.error,
      outline: eco.outline,
    );

    final TextTheme textTheme = TextTheme(
      displayLarge: TextStyle(fontWeight: FontWeight.w700, color: eco.textPrimary),
      displayMedium: TextStyle(fontWeight: FontWeight.w700, color: eco.textPrimary),
      displaySmall: TextStyle(fontWeight: FontWeight.w700, color: eco.textPrimary),
      headlineLarge: TextStyle(fontWeight: FontWeight.w700, color: eco.textPrimary),
      headlineMedium: TextStyle(fontWeight: FontWeight.w700, color: eco.textPrimary),
      headlineSmall: TextStyle(fontWeight: FontWeight.w600, color: eco.textPrimary),
      titleLarge: TextStyle(fontWeight: FontWeight.w600, color: eco.textPrimary),
      titleMedium: TextStyle(fontWeight: FontWeight.w600, color: eco.textPrimary),
      titleSmall: TextStyle(fontWeight: FontWeight.w600, color: eco.textPrimary),
      bodyLarge: TextStyle(color: eco.textBody),
      bodyMedium: TextStyle(color: eco.textBody),
      bodySmall: TextStyle(color: eco.textSecondary),
      labelLarge: TextStyle(fontWeight: FontWeight.w600, color: eco.textPrimary),
      labelMedium: TextStyle(fontWeight: FontWeight.w500, color: eco.textPrimary),
      labelSmall: TextStyle(fontWeight: FontWeight.w500, color: eco.textSecondary),
    );

    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      // Applied to the whole TextTheme; component themes below that carry
      // their own TextStyle must repeat it (they don't inherit).
      fontFamily: 'Lexend',
      extensions: [eco],
      colorScheme: scheme,
      primaryColor: eco.accent,
      scaffoldBackgroundColor: eco.background,
      textTheme: textTheme,

      appBarTheme: AppBarTheme(
        backgroundColor: eco.background,
        foregroundColor: eco.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        iconTheme: IconThemeData(color: eco.textPrimary),
        titleTextStyle: TextStyle(
          fontFamily: 'Lexend',
          color: eco.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),

      cardTheme: CardThemeData(
        color: eco.surface,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: eco.outline, width: 1),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: eco.field,
        hintStyle: TextStyle(color: eco.textSecondary),
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide.none,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: eco.accent, width: 2),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: eco.accent,
          foregroundColor: eco.onAccent,
          disabledBackgroundColor: eco.surfaceAlt,
          disabledForegroundColor: eco.textSecondary,
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          textStyle: const TextStyle(
            fontFamily: 'Lexend',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: eco.accent,
          minimumSize: const Size(44, 44),
          textStyle: const TextStyle(
            fontFamily: 'Lexend',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: eco.accent,
          side: BorderSide(color: eco.outline),
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Lexend',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: eco.background,
        selectedItemColor: eco.accent,
        unselectedItemColor: eco.textSecondary,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: const TextStyle(
          fontFamily: 'Lexend',
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: 'Lexend',
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: eco.accent,
        linearTrackColor: eco.surfaceAlt,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return eco.accent;
          }
          return isDark ? eco.outline : const Color(0xFFBFC9BC);
        }),
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return eco.accent;
          }
          return null;
        }),
        checkColor: WidgetStatePropertyAll(eco.onAccent),
      ),

      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return eco.accent;
          }
          return eco.textSecondary;
        }),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF2B3630) : const Color(0xFF2E3B2B),
        contentTextStyle: const TextStyle(
          fontFamily: 'Lexend',
          fontSize: 14,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: eco.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: eco.textPrimary,
        ),
        contentTextStyle: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 14,
          color: eco.textBody,
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: eco.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),

      popupMenuTheme: PopupMenuThemeData(
        color: eco.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 14,
          color: eco.textBody,
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: eco.accent,
        foregroundColor: eco.onAccent,
      ),

      textSelectionTheme: TextSelectionThemeData(
        cursorColor: eco.accent,
        selectionColor: eco.accent.withValues(alpha: 0.3),
        selectionHandleColor: eco.accent,
      ),

      iconTheme: IconThemeData(color: eco.textPrimary),

      dividerTheme: DividerThemeData(
        color: eco.outline,
        thickness: 1,
      ),
    );
  }
}

// Legacy theme-aware getters. Being retired in favor of `context.eco.<role>`
// (semantic_colors.dart); do not add new usages.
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
