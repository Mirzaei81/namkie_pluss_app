import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// ============================================================
/// RecycleLink — Professional Design System
/// A refined green-forward palette with rich tokens, gradients,
/// shadows and the Vazirmatn Persian typeface.
/// ============================================================
class AppColors {
  // Brand greens (kept the recycling identity, refined)
  static const primary = Color(0xFF1E8E4E); // vivid leaf green
  static const primaryDark = Color(0xFF14653A);
  static const primaryDarker = Color(0xFF0E4B2B);
  static const primaryLight = Color(0xFF4CC57E);
  static const primarySoft = Color(0xFFE7F6EE);

  // Accent (warm gold for value / rewards)
  static const accent = Color(0xFFFFB020);
  static const accentDark = Color(0xFFE08A00);
  static const accentSoft = Color(0xFFFFF4DD);

  // Secondary teal (used for buyer / contracts)
  static const teal = Color(0xFF0EA5A5);
  static const tealSoft = Color(0xFFE0F5F5);

  // Neutrals
  static const bg = Color(0xFFF4F7F4);
  static const bgAlt = Color(0xFFEFF3EF);
  static const card = Colors.white;
  static const text = Color(0xFF16261C);
  static const textMuted = Color(0xFF5C6B61);
  static const textLight = Color(0xFF8A968F);
  static const divider = Color(0xFFE4EAE5);
  static const fieldFill = Color(0xFFF6F9F6);

  // Status
  static const error = Color(0xFFE5484D);
  static const errorSoft = Color(0xFFFDECEC);
  static const success = Color(0xFF22A95B);
  static const successSoft = Color(0xFFE3F6EC);
  static const warning = Color(0xFFF59E0B);
  static const warningSoft = Color(0xFFFEF3E0);
  static const info = Color(0xFF3B82F6);
  static const infoSoft = Color(0xFFE7F0FE);

  // Gradients
  static const heroGradient = LinearGradient(
    colors: [Color(0xFF22A95B), Color(0xFF14653A)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );
  static const accentGradient = LinearGradient(
    colors: [Color(0xFFFFC24B), Color(0xFFF59E0B)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );
  static const tealGradient = LinearGradient(
    colors: [Color(0xFF2BC4C4), Color(0xFF0E7C7C)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );
}

/// Reusable elevation/shadow tokens.
class AppShadows {
  static List<BoxShadow> get sm => [
        BoxShadow(
          color: const Color(0xFF14653A).withValues(alpha: 0.06),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];
  static List<BoxShadow> get md => [
        BoxShadow(
          color: const Color(0xFF0E4B2B).withValues(alpha: 0.08),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];
  static List<BoxShadow> get lg => [
        BoxShadow(
          color: const Color(0xFF0E4B2B).withValues(alpha: 0.12),
          blurRadius: 30,
          offset: const Offset(0, 14),
        ),
      ];
  static List<BoxShadow> brand(Color c) => [
        BoxShadow(
          color: c.withValues(alpha: 0.32),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];
}

/// Spacing & radius scale.
class AppRadius {
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 22.0;
  static const xl = 28.0;
  static const pill = 999.0;
}

class AppTheme {
  static const fontFamily = 'Vazirmatn';

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.accent,
        tertiary: AppColors.teal,
        surface: AppColors.card,
        error: AppColors.error,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: AppColors.bg,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: AppColors.text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(color: AppColors.text),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size.fromHeight(54),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: AppColors.primary, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 14),
        labelStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
        floatingLabelStyle:
            const TextStyle(color: AppColors.primary, fontSize: 14),
        prefixIconColor: AppColors.textMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.error, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.error, width: 1.8),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textLight,
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(
            fontFamily: fontFamily, fontSize: 11, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(
            fontFamily: fontFamily, fontSize: 11, fontWeight: FontWeight.w500),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.primarySoft,
        labelStyle: const TextStyle(
            fontFamily: fontFamily,
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w600,
            fontSize: 12),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill)),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.text,
        contentTextStyle: const TextStyle(
            fontFamily: fontFamily, color: Colors.white, fontSize: 14),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
      ),
      textTheme: _textTheme(base.textTheme),
    );
  }

  static TextTheme _textTheme(TextTheme b) {
    return b
        .apply(
          fontFamily: fontFamily,
          bodyColor: AppColors.text,
          displayColor: AppColors.text,
        )
        .copyWith(
          displaySmall: const TextStyle(
              fontWeight: FontWeight.w800, fontSize: 26, height: 1.3),
          headlineSmall: const TextStyle(
              fontWeight: FontWeight.w800, fontSize: 22, height: 1.3),
          titleLarge: const TextStyle(
              fontWeight: FontWeight.w700, fontSize: 18, height: 1.35),
          titleMedium: const TextStyle(
              fontWeight: FontWeight.w700, fontSize: 16, height: 1.4),
          bodyLarge: const TextStyle(
              fontWeight: FontWeight.w500, fontSize: 15, height: 1.6),
          bodyMedium: const TextStyle(
              fontWeight: FontWeight.w400, fontSize: 14, height: 1.6),
          labelLarge: const TextStyle(
              fontWeight: FontWeight.w700, fontSize: 14, height: 1.2),
        );
  }
}
