import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';
import 'tokens.dart';

abstract final class AppTheme() {
  static ThemeData light() => _build(AppPalette.light, Brightness.light);
  static ThemeData dark() => _build(AppPalette.dark, Brightness.dark);

  static ThemeData _build(AppPalette palette, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: palette.primary,
          brightness: brightness,
        ).copyWith(
          primary: palette.primary,
          onPrimary: palette.onPrimary,
          surface: palette.surface,
          onSurface: palette.text,
          error: palette.danger,
          onError: palette.onDanger,
          outline: palette.borderStrong,
        );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      textTheme: AppTypography.textTheme(palette.text, palette.textMuted),
      dividerColor: palette.border,
      shadowColor: Colors.transparent,
      applyElevationOverlayColor: false,
      cardTheme: CardThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        color: palette.surface,
        margin: EdgeInsets.zero,
        shape: _outlined(palette.border),
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        backgroundColor: palette.surface,
        shape: _outlined(palette.border),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        elevation: 0,
        modalElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        color: palette.surface,
        shape: _outlined(palette.border),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          elevation: const WidgetStatePropertyAll(0),
          shadowColor: const WidgetStatePropertyAll(Colors.transparent),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          backgroundColor: WidgetStatePropertyAll(palette.surface),
          side: WidgetStatePropertyAll(BorderSide(color: palette.border)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        disabledElevation: 0,
      ),
      splashFactory: InkSparkle.splashFactory,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        isDense: true,
        fillColor: palette.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + AppSpacing.xxs,
        ),
        border: _border(palette.border),
        enabledBorder: _border(palette.border),
        focusedBorder: _border(palette.primary, width: EgTokens.focusWidth),
        errorBorder: _border(palette.danger),
        focusedErrorBorder: _border(palette.danger, width: EgTokens.focusWidth),
        hintStyle: TextStyle(color: palette.textSubtle),
        errorStyle: TextStyle(color: palette.onDangerSoft),
      ),
      extensions: [palette],
      fontFamily: AppTypography.family,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      checkboxTheme: CheckboxThemeData(
        visualDensity: VisualDensity.compact,
        side: BorderSide(color: palette.borderStrong, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.badge),
      ),
      listTileTheme: const ListTileThemeData(
        dense: true,
        visualDensity: VisualDensity.compact,
        minTileHeight: AppSpacing.control,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: AppSpacing.headerBarHeight,
        titleSpacing: 0,
        titleTextStyle: AppTypography.textTheme(
          palette.text,
          palette.textMuted,
        ).titleLarge,
        shape: Border(bottom: BorderSide(color: palette.border)),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) =>
            const Icon(Icons.arrow_back_ios_new_rounded, size: AppSpacing.icon),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: palette.text,
        unselectedLabelColor: palette.textMuted,
        indicatorColor: palette.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: palette.border,
        labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        tabAlignment: TabAlignment.start,
        labelStyle: AppTypography.textTheme(
          palette.text,
          palette.textMuted,
        ).labelLarge,
        unselectedLabelStyle: AppTypography.textTheme(
          palette.text,
          palette.textMuted,
        ).labelMedium,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.link,
          minimumSize: const Size(0, AppSpacing.controlSm),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
          textStyle: AppTypography.textTheme(
            palette.text,
            palette.textMuted,
          ).labelLarge?.copyWith(decoration: TextDecoration.underline),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 58,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        backgroundColor: palette.background,
        indicatorColor: palette.primarySoft,
        indicatorShape: const CircleBorder(),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontFamily: AppTypography.family,
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: palette.textMuted,
          ),
        ),
        iconTheme: WidgetStatePropertyAll(
          IconThemeData(size: 22, color: palette.textMuted),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: palette.text,
        contentTextStyle: TextStyle(
          color: palette.background,
          fontFamily: AppTypography.family,
        ),
        actionTextColor: palette.background,
        showCloseIcon: true,
        closeIconColor: palette.background,
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        space: 1,
        thickness: EgTokens.borderWidth,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: palette.link),
      focusColor: palette.primary,
    );
  }

  static RoundedRectangleBorder _outlined(Color color) =>
      RoundedRectangleBorder(
        borderRadius: AppRadius.card,
        side: BorderSide(color: color),
      );

  static OutlineInputBorder _border(Color color, {double? width}) =>
      OutlineInputBorder(
        borderRadius: AppRadius.field,
        borderSide: BorderSide(
          color: color,
          width: width ?? EgTokens.borderWidth,
        ),
      );
}
