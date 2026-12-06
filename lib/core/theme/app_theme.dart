import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Central "Daylight" theme. Type scale: title 22, card title 16 semibold,
/// body 14, caption 12.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _build(
    const ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.teal,
      onPrimary: Colors.white,
      primaryContainer: AppColors.lightTealContainer,
      onPrimaryContainer: AppColors.lightOnTealContainer,
      secondary: AppColors.teal,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.lightTealContainer,
      onSecondaryContainer: AppColors.lightOnTealContainer,
      tertiary: AppColors.teal,
      onTertiary: Colors.white,
      error: AppColors.error,
      onError: Colors.white,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightText,
      surfaceContainerLowest: AppColors.lightBackground,
      surfaceContainerHighest: AppColors.lightMuted,
      onSurfaceVariant: AppColors.lightTextSecondary,
      outline: AppColors.lightBorder,
      outlineVariant: AppColors.lightBorder,
    ),
    AppColors.lightBackground,
  );

  static ThemeData get darkTheme => _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.teal,
      onPrimary: Colors.white,
      primaryContainer: AppColors.darkTealContainer,
      onPrimaryContainer: AppColors.darkOnTealContainer,
      secondary: AppColors.teal,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.darkTealContainer,
      onSecondaryContainer: AppColors.darkOnTealContainer,
      tertiary: AppColors.teal,
      onTertiary: Colors.white,
      error: AppColors.errorDark,
      onError: Colors.black,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkText,
      surfaceContainerLowest: AppColors.darkBackground,
      surfaceContainerHighest: AppColors.darkMuted,
      onSurfaceVariant: AppColors.darkTextSecondary,
      outline: AppColors.darkBorder,
      outlineVariant: AppColors.darkBorder,
    ),
    AppColors.darkBackground,
  );

  static ThemeData _build(ColorScheme cs, Color background) {
    TextStyle inter(double size, FontWeight weight, Color color) =>
        GoogleFonts.inter(fontSize: size, fontWeight: weight, color: color);

    final textTheme = TextTheme(
      displayLarge: inter(22, FontWeight.w700, cs.onSurface),
      displayMedium: inter(16, FontWeight.w600, cs.onSurface),
      headlineSmall: inter(22, FontWeight.w700, cs.onSurface),
      titleLarge: inter(22, FontWeight.w700, cs.onSurface),
      titleMedium: inter(16, FontWeight.w600, cs.onSurface),
      titleSmall: inter(14, FontWeight.w600, cs.onSurface),
      bodyLarge: inter(14, FontWeight.w400, cs.onSurface),
      bodyMedium: inter(14, FontWeight.w400, cs.onSurfaceVariant),
      bodySmall: inter(12, FontWeight.w400, cs.onSurfaceVariant),
      labelLarge: inter(14, FontWeight.w600, cs.onSurface),
      labelMedium: inter(12, FontWeight.w500, cs.onSurfaceVariant),
      labelSmall: inter(12, FontWeight.w500, cs.onSurfaceVariant),
    );

    final border = BorderSide(color: cs.outline);
    OutlineInputBorder inputBorder(Color c, [double w = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: cs.brightness,
      colorScheme: cs,
      primaryColor: cs.primary,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      fontFamily: GoogleFonts.inter().fontFamily,
      textTheme: textTheme,
      dividerTheme: DividerThemeData(color: cs.outline, thickness: 1, space: 1),
      cardTheme: CardThemeData(
        color: cs.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: border,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: cs.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: cs.onSurface),
        titleTextStyle: inter(22, FontWeight.w700, cs.onSurface),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          minimumSize: const Size(0, 48),
          textStyle: inter(14, FontWeight.w600, cs.onPrimary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          elevation: 0,
          minimumSize: const Size(0, 48),
          textStyle: inter(14, FontWeight.w600, cs.onPrimary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.onSurface,
          side: border,
          minimumSize: const Size(0, 48),
          textStyle: inter(14, FontWeight.w600, cs.onSurface),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cs.primary,
          textStyle: inter(14, FontWeight.w600, cs.primary),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cs.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: inputBorder(cs.outline),
        enabledBorder: inputBorder(cs.outline),
        focusedBorder: inputBorder(cs.primary, 2),
        errorBorder: inputBorder(cs.error),
        focusedErrorBorder: inputBorder(cs.error, 2),
        hintStyle: inter(14, FontWeight.w400, cs.onSurfaceVariant),
        labelStyle: inter(14, FontWeight.w400, cs.onSurfaceVariant),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: cs.primary,
        selectionColor: cs.primary.withValues(alpha: 0.25),
        selectionHandleColor: cs.primary,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: cs.surface,
          border: inputBorder(cs.outline),
        ),
      ),
      listTileTheme: ListTileThemeData(
        textColor: cs.onSurface,
        iconColor: cs.onSurfaceVariant,
        titleTextStyle: inter(14, FontWeight.w500, cs.onSurface),
        subtitleTextStyle: inter(12, FontWeight.w400, cs.onSurfaceVariant),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cs.surfaceContainerHighest,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: inter(12, FontWeight.w500, cs.onSurface),
        secondaryLabelStyle: inter(12, FontWeight.w500, cs.onSurfaceVariant),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : cs.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? cs.primary
              : cs.surfaceContainerHighest,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? cs.primary : cs.outline,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? cs.primary
              : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(cs.onPrimary),
        side: BorderSide(color: cs.onSurfaceVariant, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: cs.primary,
        linearTrackColor: cs.surfaceContainerHighest,
        circularTrackColor: cs.surfaceContainerHighest,
      ),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: cs.onSurfaceVariant,
        collapsedIconColor: cs.onSurfaceVariant,
        textColor: cs.onSurface,
        collapsedTextColor: cs.onSurface,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: cs.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: border,
        ),
        textStyle: inter(14, FontWeight.w500, cs.onSurface),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: border,
        ),
        titleTextStyle: inter(16, FontWeight.w600, cs.onSurface),
        contentTextStyle: inter(14, FontWeight.w400, cs.onSurfaceVariant),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 64,
        indicatorColor: cs.primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? cs.primary
                : cs.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => inter(
            12,
            s.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            s.contains(WidgetState.selected) ? cs.primary : cs.onSurfaceVariant,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: cs.onSurface,
        contentTextStyle: inter(14, FontWeight.w400, cs.surface),
        actionTextColor: cs.primaryContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? cs.primaryContainer
                : cs.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? cs.onPrimaryContainer
                : cs.onSurfaceVariant,
          ),
          side: WidgetStatePropertyAll(border),
        ),
      ),
    );
  }
}
