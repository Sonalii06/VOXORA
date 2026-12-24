import 'package:material_ui/material_ui.dart';

import 'voxora_colors.dart';
import 'voxora_spacing.dart';
import 'voxora_typography.dart';

/// Builds the VOXORA dark [ThemeData] grounded in tonal layering,
/// hairline borders, and restrained elevation.
abstract final class VoxoraTheme {
  /// Set [reduceMotion] to replace animated page transitions with cuts.
  static ThemeData dark({bool reduceMotion = false}) {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: VoxoraColors.primary,
      onPrimary: VoxoraColors.onPrimary,
      secondary: VoxoraColors.textSecondary,
      onSecondary: VoxoraColors.background,
      error: VoxoraColors.error,
      onError: VoxoraColors.textPrimary,
      surface: VoxoraColors.surface,
      onSurface: VoxoraColors.textPrimary,
      onSurfaceVariant: VoxoraColors.textSecondary,
      outline: VoxoraColors.border,
      outlineVariant: VoxoraColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: VoxoraTypography.uiFontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: VoxoraColors.background,
      canvasColor: VoxoraColors.background,
      textTheme: VoxoraTypography.textTheme,
      dividerTheme: const DividerThemeData(
        color: VoxoraColors.border,
        thickness: VoxoraSpacing.borderWidth,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: VoxoraColors.sidebar,
        foregroundColor: VoxoraColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: VoxoraTypography.titleLarge,
        surfaceTintColor: Colors.transparent,
        shape: Border(
          bottom: BorderSide(
            color: VoxoraColors.border,
            width: VoxoraSpacing.borderWidth,
          ),
        ),
      ),
      cardTheme: const CardThemeData(
        color: VoxoraColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: VoxoraSpacing.borderRadiusMd,
          side: BorderSide(
            color: VoxoraColors.border,
            width: VoxoraSpacing.borderWidth,
          ),
        ),
      ),
      iconTheme: const IconThemeData(
        color: VoxoraColors.textSecondary,
        size: 20,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: VoxoraColors.surface,
        contentPadding: EdgeInsets.symmetric(
          horizontal: VoxoraSpacing.md,
          vertical: VoxoraSpacing.sm,
        ),
        hintStyle: VoxoraTypography.bodyMedium,
        labelStyle: VoxoraTypography.labelMedium,
        border: OutlineInputBorder(
          borderRadius: VoxoraSpacing.borderRadiusSm,
          borderSide: BorderSide(
            color: VoxoraColors.border,
            width: VoxoraSpacing.borderWidth,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: VoxoraSpacing.borderRadiusSm,
          borderSide: BorderSide(
            color: VoxoraColors.border,
            width: VoxoraSpacing.borderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: VoxoraSpacing.borderRadiusSm,
          borderSide: BorderSide(
            color: VoxoraColors.primary,
            width: VoxoraSpacing.borderWidth,
          ),
        ),
      ),
      pageTransitionsTheme: reduceMotion
          ? PageTransitionsTheme(
              builders: {
                for (final platform in TargetPlatform.values)
                  platform: const _InstantPageTransitionsBuilder(),
              },
            )
          : const PageTransitionsTheme(),
      splashColor: VoxoraColors.primary.withValues(alpha: 0.08),
      highlightColor: VoxoraColors.primary.withValues(alpha: 0.05),
    );
  }
}

/// Shows the incoming page immediately for users who prefer reduced motion.
class _InstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const _InstantPageTransitionsBuilder();

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
