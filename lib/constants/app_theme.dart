import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import '../services/theme_controller.dart';
import 'app_colors.dart';
import 'app_motion.dart';
import 'app_radius.dart';
import 'app_spacing.dart';

/// US-060: the whole look of the app in one place, built from the colour,
/// spacing, radius and motion tokens. Every screen picks it up through
/// Theme.of(context), so a screen nobody edits still gets the new cards,
/// buttons, fields, sheets and transitions.
///
/// AppColors are getters that already answer for light or dark mode, so the
/// same builder makes both themes: main.dart calls [build] again whenever
/// ThemeController changes.
class AppTheme {
  AppTheme._();

  /// Headings and titles only. It has no Nepali letters, so Devanagari text
  /// falls back to the phone's own font, and body text always uses it.
  static const String headingFont = 'PlusJakartaSans';

  /// One variable font file holds every weight, so the weight is also set on
  /// its 'wght' axis.
  static TextStyle _heading(double size, FontWeight weight, double height) => TextStyle(
        fontFamily: headingFont,
        fontSize: size,
        fontWeight: weight,
        fontVariations: [FontVariation('wght', weight.value.toDouble())],
        height: height,
        letterSpacing: -0.2,
      );

  /// The type scale. Body text has a line height of 1.4 so Nepali vowel
  /// signs above and below the line are never clipped; headings use 1.25.
  static TextTheme textTheme() {
    final navy = AppColors.navy;
    final text = AppColors.textPrimary;
    final muted = AppColors.textSecondary;
    return TextTheme(
      displayLarge: _heading(34, FontWeight.w800, 1.2).copyWith(color: navy),
      displayMedium: _heading(30, FontWeight.w800, 1.2).copyWith(color: navy),
      displaySmall: _heading(26, FontWeight.w700, 1.25).copyWith(color: navy),
      headlineLarge: _heading(26, FontWeight.w700, 1.25).copyWith(color: navy),
      headlineMedium: _heading(24, FontWeight.w700, 1.25).copyWith(color: navy),
      headlineSmall: _heading(22, FontWeight.w700, 1.25).copyWith(color: navy),
      titleLarge: _heading(20, FontWeight.w700, 1.3).copyWith(color: navy),
      titleMedium: _heading(17, FontWeight.w700, 1.3).copyWith(color: navy),
      titleSmall: _heading(15, FontWeight.w600, 1.3).copyWith(color: navy),
      bodyLarge: TextStyle(fontSize: 16, height: 1.4, color: text),
      bodyMedium: TextStyle(fontSize: 14, height: 1.4, color: text),
      bodySmall: TextStyle(fontSize: 12, height: 1.4, color: muted),
      labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.3, color: text),
      labelMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.3, color: text),
      labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, height: 1.3, color: muted),
    );
  }

  static ThemeData build() {
    final dark = ThemeController.instance.isDark;
    final brightness = dark ? Brightness.dark : Brightness.light;
    final type = textTheme();
    final pill = const StadiumBorder();
    const buttonSize = Size(64, AppSpacing.minTap);
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.sm);

    OutlineInputBorder field(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: color, width: width),
        );

    final scheme = ColorScheme.fromSeed(seedColor: AppColors.blue, brightness: brightness).copyWith(
      primary: AppColors.blue,
      onPrimary: AppColors.onBlue,
      primaryContainer: AppColors.blueSoft,
      onPrimaryContainer: AppColors.navy,
      // The tape yellow is the signature accent for badges, fit and scans.
      secondary: AppColors.tape,
      onSecondary: AppColors.brandNavy,
      secondaryContainer: AppColors.blueSoft,
      onSecondaryContainer: AppColors.navy,
      surface: AppColors.card,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceContainerLowest: AppColors.card,
      surfaceContainerLow: AppColors.card,
      surfaceContainer: AppColors.card,
      surfaceContainerHigh: AppColors.card,
      surfaceContainerHighest: AppColors.border,
      outline: AppColors.border,
      outlineVariant: AppColors.border,
      error: AppColors.error,
      onError: AppColors.background,
      // The text and background of a snack bar: the other way round from the page.
      inverseSurface: AppColors.navy,
      onInverseSurface: AppColors.background,
      surfaceTint: Colors.transparent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      textTheme: type,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      dividerTheme: DividerThemeData(color: AppColors.border, thickness: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: AppColors.blue),
      textSelectionTheme: TextSelectionThemeData(cursorColor: AppColors.blue),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.navy,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: type.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardAll, side: BorderSide(color: AppColors.border)),
      ),
      // Filled: the one main action on a screen.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.blue,
          foregroundColor: AppColors.onBlue,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: pill,
          textStyle: type.labelLarge,
        ),
      ),
      // Elevated looks the same as filled, so older screens match.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.blue,
          foregroundColor: AppColors.onBlue,
          elevation: 0,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: pill,
          textStyle: type.labelLarge,
        ),
      ),
      // Outlined: the second choice next to a filled button.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          side: BorderSide(color: AppColors.border),
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: pill,
          textStyle: type.labelLarge,
        ),
      ),
      // Text: small, low-key actions like "Forgot password?".
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.blue,
          minimumSize: buttonSize,
          shape: pill,
          textStyle: type.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(AppSpacing.minTap, AppSpacing.minTap)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.blue,
        foregroundColor: AppColors.onBlue,
        elevation: 2,
        shape: pill,
        extendedTextStyle: type.labelLarge,
      ),
      // Labels sit above the field, with helper text and errors below it.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
        labelStyle: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
        floatingLabelStyle: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600),
        hintStyle: TextStyle(color: AppColors.textSecondary),
        helperStyle: TextStyle(color: AppColors.textSecondary, height: 1.4),
        errorStyle: TextStyle(color: AppColors.error, height: 1.4),
        helperMaxLines: 2,
        errorMaxLines: 2,
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
        border: field(AppColors.border),
        enabledBorder: field(AppColors.border),
        focusedBorder: field(AppColors.blue, 2),
        errorBorder: field(AppColors.error),
        focusedErrorBorder: field(AppColors.error, 2),
        disabledBorder: field(AppColors.border.withValues(alpha: 0.5)),
      ),
      chipTheme: ChipThemeData(
        shape: StadiumBorder(side: BorderSide(color: AppColors.border)),
        side: BorderSide(color: AppColors.border),
        backgroundColor: AppColors.card,
        selectedColor: AppColors.blueSoft,
        checkmarkColor: AppColors.blue,
        labelStyle: type.labelMedium?.copyWith(color: AppColors.navy),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xxs),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.textSecondary,
        textColor: AppColors.textPrimary,
        titleTextStyle: type.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: type.bodyMedium?.copyWith(color: AppColors.textSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        minVerticalPadding: AppSpacing.xs,
      ),
      // Rounded at the top. Sheets ask for the drag handle themselves, since
      // a few draw their own.
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.card,
        modalBackgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
        dragHandleColor: AppColors.border,
        dragHandleSize: const Size(40, 4),
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.sheet))),
        titleTextStyle: type.titleLarge,
        contentTextStyle: type.bodyMedium?.copyWith(color: AppColors.textSecondary),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
        contentTextStyle: type.bodyMedium?.copyWith(color: AppColors.background),
        actionTextColor: AppColors.background,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        insetPadding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.blueSoft,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => type.labelSmall?.copyWith(
            fontSize: 12,
            color: states.contains(WidgetState.selected) ? AppColors.navy : AppColors.textSecondary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) =>
              IconThemeData(color: states.contains(WidgetState.selected) ? AppColors.blue : AppColors.textSecondary),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.navy,
        unselectedLabelColor: AppColors.textSecondary,
        indicatorColor: AppColors.blue,
        dividerColor: AppColors.border,
        labelStyle: type.labelLarge,
        unselectedLabelStyle: type.labelLarge,
      ),
      // Android: the predictive back animation. iOS: the usual slide from the side.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }

  /// How long a theme change animates. Kept short so switching dark mode
  /// never looks slow.
  static const Duration themeChange = AppMotion.normal;
}
