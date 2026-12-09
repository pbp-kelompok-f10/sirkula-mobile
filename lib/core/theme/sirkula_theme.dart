import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'sirkula_colors.dart';

/// Jarak dan sudut yang dipakai bersama, supaya tata letak seragam.
abstract final class SirkulaSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;

  /// Jarak kiri-kanan halaman.
  static const page = 16.0;
}

abstract final class SirkulaRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const pill = 999.0;
}

/// Tema aplikasi berdasarkan Figma: font Poppins, hijau Sirkula,
/// input abu-abu membulat, chip outline, dan kartu bergaris tepi.
/// Ikon status bar gelap di atas latar terang (dipakai di seluruh app).
const sirkulaStatusBarStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
);

abstract final class SirkulaTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: SirkulaColors.primary,
      primary: SirkulaColors.primary,
      secondary: SirkulaColors.accent,
      error: SirkulaColors.error,
      surface: SirkulaColors.background,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: SirkulaColors.background,
    );
    final text = base.textTheme.apply(
      bodyColor: SirkulaColors.text,
      displayColor: SirkulaColors.text,
    );
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SirkulaRadius.md),
    );
    return base.copyWith(
      textTheme: text.copyWith(
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        titleMedium: text.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: SirkulaColors.textStrong,
        ),
        titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: const AppBarTheme(
        systemOverlayStyle: sirkulaStatusBarStyle,
        backgroundColor: SirkulaColors.background,
        foregroundColor: SirkulaColors.primary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: SirkulaColors.textStrong,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: SirkulaColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SirkulaColors.inputFill,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: SirkulaSpacing.lg,
          vertical: 14,
        ),
        hintStyle: const TextStyle(color: SirkulaColors.textMuted),
        prefixIconColor: SirkulaColors.textMuted,
        suffixIconColor: SirkulaColors.textMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SirkulaRadius.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SirkulaRadius.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SirkulaRadius.md),
          borderSide: const BorderSide(color: SirkulaColors.primary),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SirkulaRadius.md),
          borderSide: const BorderSide(color: SirkulaColors.error),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: SirkulaColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: SirkulaColors.disabled,
          minimumSize: const Size(0, 48),
          shape: rounded,
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SirkulaColors.primary,
          backgroundColor: SirkulaColors.cream,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: SirkulaColors.primary, width: 1.5),
          shape: rounded,
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: SirkulaColors.accent),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SirkulaColors.cream,
        selectedColor: SirkulaColors.primary,
        side: const BorderSide(color: SirkulaColors.primary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkulaRadius.sm),
        ),
        labelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          color: SirkulaColors.primary,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          color: Colors.white,
        ),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: SirkulaSpacing.sm),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkulaRadius.md),
          side: const BorderSide(color: Color(0xffe4e4dc)),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        side: const BorderSide(color: SirkulaColors.textMuted),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? SirkulaColors.primary
              : Colors.transparent,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: SirkulaColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: SirkulaColors.primary,
      ),
    );
  }
}
