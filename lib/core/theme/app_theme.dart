import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'mobile_tokens.dart';
import 'mobile_type.dart';

abstract final class AppTheme {
  /// Existing application defaults for independently owned feature screens.
  static ThemeData get base => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bgCanvas,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.brand,
      primary: AppColors.brand,
      surface: AppColors.bgSurface,
    ),
  );

  /// Apply to a module subtree when adopting compact mobile controls.
  static ThemeData get mobile {
    final theme = base;
    final control = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    );
    final card = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.card),
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
      borderSide: const BorderSide(color: AppColors.borderDefault),
    );
    const target = Size(0, AppDimensions.touch);
    return theme.copyWith(
      colorScheme: theme.colorScheme.copyWith(
        error: AppColors.danger,
        secondary: AppColors.accent,
        onSurface: AppColors.textPrimary,
      ),
      textTheme: theme.textTheme.copyWith(
        bodyMedium: MobileType.body.style(),
        titleLarge: MobileType.page.style(),
        titleMedium: MobileType.section.style(),
        labelLarge: MobileType.control.style(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brand,
          foregroundColor: AppColors.textOnBrand,
          minimumSize: target,
          shape: control,
          textStyle: MobileType.control.style(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.bgSubtle,
          foregroundColor: AppColors.textPrimary,
          minimumSize: target,
          shape: control,
          side: const BorderSide(color: AppColors.borderDefault, width: 1.5),
          textStyle: MobileType.control.style(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.brand,
          minimumSize: target,
          shape: control,
          textStyle: MobileType.control.style(),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgSurface,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.borderBrand, width: 2),
        ),
        contentPadding: const EdgeInsets.all(AppSpacing.inset),
        labelStyle: MobileType.control.style(),
        hintStyle: MobileType.body.style(AppColors.textMuted),
      ),
      cardTheme: CardThemeData(
        shape: card,
        elevation: 0,
        color: AppColors.bgSurface,
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        constraints: const BoxConstraints(
          minWidth: 280,
          maxWidth: AppDimensions.maxDialogWidth,
        ),
        insetPadding: const EdgeInsets.all(AppSpacing.margin),
        shape: card,
        backgroundColor: AppColors.bgSurface,
        titleTextStyle: MobileType.page.style(),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.brand,
        selectionColor: AppColors.brandLight,
        selectionHandleColor: AppColors.brand,
      ),
    );
  }
}
