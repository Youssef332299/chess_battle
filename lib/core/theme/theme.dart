import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,

    brightness: Brightness.dark,

    fontFamily: AppTextStyles.fontFamily,

    scaffoldBackgroundColor:
    AppColors.background,

    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      secondary: AppColors.primaryLight,

      surface: AppColors.surface,

      error: AppColors.danger,
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor:
      AppColors.background,

      elevation: 0,

      centerTitle: false,

      foregroundColor:
      AppColors.textPrimary,
    ),

    cardTheme: CardThemeData(
      color: AppColors.surface,

      elevation: 0,

      shape: RoundedRectangleBorder(
        borderRadius:
        BorderRadius.circular(16),

        side: const BorderSide(
          color: AppColors.border,
        ),
      ),
    ),

    inputDecorationTheme:
    InputDecorationTheme(
      filled: true,

      fillColor:
      AppColors.surfaceDark,

      hintStyle:
      AppTextStyles.small.copyWith(
        color:
        AppColors.textMuted,
      ),

      labelStyle:
      AppTextStyles.label,

      contentPadding:
      const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 13,
      ),

      border:
      OutlineInputBorder(
        borderRadius:
        BorderRadius.circular(10),

        borderSide:
        const BorderSide(
          color:
          AppColors.border,
        ),
      ),

      enabledBorder:
      OutlineInputBorder(
        borderRadius:
        BorderRadius.circular(10),

        borderSide:
        const BorderSide(
          color:
          AppColors.border,
        ),
      ),

      focusedBorder:
      OutlineInputBorder(
        borderRadius:
        BorderRadius.circular(10),

        borderSide:
        const BorderSide(
          color:
          AppColors.borderFocused,

          width: 1.4,
        ),
      ),
    ),

    elevatedButtonTheme:
    ElevatedButtonThemeData(
      style:
      ElevatedButton.styleFrom(
        backgroundColor:
        AppColors.primary,

        foregroundColor:
        Colors.white,

        elevation: 0,

        minimumSize:
        const Size(
          double.infinity,
          48,
        ),

        shape:
        RoundedRectangleBorder(
          borderRadius:
          BorderRadius.circular(10),
        ),

        textStyle:
        AppTextStyles.button,
      ),
    ),

    textTheme:
    const TextTheme(
      displayLarge:
      AppTextStyles.display,

      headlineLarge:
      AppTextStyles.h1,

      headlineMedium:
      AppTextStyles.h2,

      headlineSmall:
      AppTextStyles.h3,

      bodyLarge:
      AppTextStyles.bodyLarge,

      bodyMedium:
      AppTextStyles.body,

      labelLarge:
      AppTextStyles.button,

      labelMedium:
      AppTextStyles.label,

      labelSmall:
      AppTextStyles.caption,
    ),
  );
}