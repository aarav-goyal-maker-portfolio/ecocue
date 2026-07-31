import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Re-export the role tokens so every screen that imports the theme can use
// `context.eco.<role>` without a second import.
export 'package:ecohealth/constants/semantic_colors.dart';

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

extension AppThemeExtension on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
