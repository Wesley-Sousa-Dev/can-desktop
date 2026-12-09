import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_shadows.dart';
import 'app_text_styles.dart';

/// Tema único, de fundo escuro, como o manual pede. Os widgets da Can usam os
/// tokens direto; o ThemeData cobre o que vem do Flutter (seleção de texto,
/// barra de rolagem, menus dos seletores, calendário).
abstract final class AppTheme {
  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.title,
      secondary: AppColors.primaryFocus,
      onSecondary: AppColors.onAccent,
      error: AppColors.destructive,
      onError: AppColors.onAccent,
      surface: AppColors.panel,
      onSurface: AppColors.title,
      surfaceContainerHighest: AppColors.card,
      outline: AppColors.borderInput,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      fontFamily: AppTextStyles.bodyFontFamily,
      textTheme: TextTheme(
        bodyLarge: AppTextStyles.medium,
        bodyMedium: AppTextStyles.medium,
        bodySmall: AppTextStyles.small,
        labelLarge: AppTextStyles.medium.emphasized,
      ),
      // O foco usa o contorno próprio da Can, não o realce do Material.
      focusColor: Colors.transparent,
      hoverColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.primaryFocus,
        selectionColor: AppColors.primary.withValues(alpha: 0.5),
        selectionHandleColor: AppColors.primaryFocus,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.hovered) || states.contains(WidgetState.dragged)
              ? AppColors.borderInput
              : AppColors.border,
        ),
        thickness: const WidgetStatePropertyAll(8),
        radius: AppRadii.full,
        crossAxisMargin: 2,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: AppRadii.mediumAll,
          boxShadow: AppShadows.medium,
        ),
        textStyle: AppTextStyles.small,
        waitDuration: const Duration(milliseconds: 500),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.panel,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.largeAll),
        titleTextStyle: AppTextStyles.xLarge,
        contentTextStyle: AppTextStyles.medium,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.panel,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: AppColors.card,
        headerForegroundColor: AppColors.title,
        dayForegroundColor: const WidgetStatePropertyAll(AppColors.title),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? AppColors.primary : null,
        ),
        todayForegroundColor: const WidgetStatePropertyAll(AppColors.primaryFocus),
        todayBorder: const BorderSide(color: AppColors.primaryFocus),
        yearForegroundColor: const WidgetStatePropertyAll(AppColors.title),
        yearBackgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? AppColors.primary : null,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.largeAll),
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: AppColors.primaryFocus),
        confirmButtonStyle: TextButton.styleFrom(foregroundColor: AppColors.primaryFocus),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: AppColors.primaryFocus)),
      iconTheme: const IconThemeData(color: AppColors.title, size: 20),
      dividerColor: AppColors.border,
      visualDensity: VisualDensity.standard,
    );
  }
}
