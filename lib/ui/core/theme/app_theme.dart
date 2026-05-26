import 'package:calendar_view/calendar_view.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      textTheme: GoogleFonts.interTextTheme(),
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.primaryContainer,
        onPrimaryContainer: AppColors.onPrimaryContainer,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onSecondary,
        secondaryContainer: AppColors.secondaryContainer,
        onSecondaryContainer: AppColors.onSecondaryContainer,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        surfaceContainerLowest: AppColors.surfaceContainerLowest,
        surfaceContainerLow: AppColors.surfaceContainerLow,
        surfaceContainer: AppColors.surfaceContainer,
        surfaceContainerHighest: AppColors.surfaceContainerHighest,
        error: AppColors.error,
        onError: AppColors.onError,
        errorContainer: AppColors.errorContainer,
        onErrorContainer: AppColors.onErrorContainer,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
      ),
      extensions: [
        MonthViewThemeData(
          cellInMonthColor: AppColors.surfaceContainerLowest,
          cellNotInMonthColor: AppColors.surfaceContainerLow,
          cellTextColor: AppColors.onSurface,
          cellBorderColor: AppColors.secondary.withValues(alpha: 0.15),
          weekDayTileColor: AppColors.secondary.withValues(alpha: 0.1),
          weekDayTextColor: AppColors.onSurface,
          weekDayBorderColor: AppColors.secondary.withValues(alpha: 0.15),
          headerIconColor: AppColors.onSurfaceVariant,
          headerTextColor: AppColors.onSurface,
          headerBackgroundColor: Colors.transparent,
          cellHighlightColor: AppColors.secondary,
        ),
      ],
    );
  }
}
