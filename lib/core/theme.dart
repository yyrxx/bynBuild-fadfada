import 'package:flutter/material.dart';

/// Brand palette: black / violet / blue with a calm cyan accent.
class AppColors {
  static const Color bg = Color(0xFF06050D);
  static const Color bg2 = Color(0xFF0B0918);
  static const Color bg3 = Color(0xFF120C26);
  static const Color surface = Color(0xFF15102A);
  static const Color surfaceAlt = Color(0xFF1C1533);

  static const Color violet = Color(0xFF8B5CF6);
  static const Color violetDeep = Color(0xFF6D28D9);
  static const Color indigo = Color(0xFF4F46E5);
  static const Color blue = Color(0xFF3B82F6);
  static const Color sky = Color(0xFF38BDF8);
  static const Color cyan = Color(0xFF22D3EE);
  static const Color pink = Color(0xFFEC4899);

  static const Color danger = Color(0xFFEF4444);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);

  static const Color text = Color(0xFFF6F4FF);
  static const Color muted = Color(0xFFA49CC4);
  static const Color hairline = Color(0x1FFFFFFF);

  static const Color lightBg = Color(0xFFF6F4FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF16112B);
  static const Color lightMuted = Color(0xFF6B6485);

  static const LinearGradient brand = LinearGradient(
    colors: [violet, blue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient brandWide = LinearGradient(
    colors: [violetDeep, indigo, blue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkBackground = LinearGradient(
    colors: [Color(0xFF05040A), Color(0xFF0A0819), Color(0xFF140C2B)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient lightBackground = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF1ECFF)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient storyRing = LinearGradient(
    colors: [cyan, violet, pink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AppTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: AppColors.violet,
      onPrimary: Colors.white,
      secondary: AppColors.blue,
      onSecondary: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.danger,
      onError: Colors.white,
    );
    return _build(
      scheme: scheme,
      background: AppColors.bg,
      muted: AppColors.muted,
      isDark: true,
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: AppColors.violetDeep,
      onPrimary: Colors.white,
      secondary: AppColors.indigo,
      onSecondary: Colors.white,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightText,
      error: AppColors.danger,
      onError: Colors.white,
    );
    return _build(
      scheme: scheme,
      background: AppColors.lightBg,
      muted: AppColors.lightMuted,
      isDark: false,
    );
  }

  static ThemeData _build({
    required ColorScheme scheme,
    required Color background,
    required Color muted,
    required bool isDark,
  }) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: isDark ? Brightness.dark : Brightness.light,
    );

    return base.copyWith(
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: isDark ? AppColors.hairline : const Color(0x14000000),
      textTheme: base.textTheme.apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: scheme.onSurface),
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
      iconTheme: IconThemeData(color: scheme.onSurface, size: 22),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? Colors.white.withOpacity(0.045)
            : Colors.black.withOpacity(0.035),
        hintStyle: TextStyle(color: muted, fontSize: 14),
        labelStyle: TextStyle(color: muted, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: isDark ? AppColors.hairline : const Color(0x14000000),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: isDark ? AppColors.hairline : const Color(0x14000000),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.violet, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? AppColors.surfaceAlt : const Color(0xFF221B3A),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? AppColors.bg2 : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.violet,
      ),
    );
  }
}
