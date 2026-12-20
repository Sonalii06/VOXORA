import 'package:material_ui/material_ui.dart';

import 'voxora_colors.dart';

/// VOXORA typography scale.
///
/// Uses bundled local [Inter] for UI text and [JetBrainsMono] for technical
/// telemetry (timers, latency, identifiers, scores, turn counters).
abstract final class VoxoraTypography {
  static const String uiFontFamily = 'Inter';
  static const String monoFontFamily = 'JetBrainsMono';

  static const TextStyle displaySmall = TextStyle(
    fontFamily: uiFontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.6,
    color: VoxoraColors.textPrimary,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontFamily: uiFontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.4,
    color: VoxoraColors.textPrimary,
  );

  static const TextStyle titleLarge = TextStyle(
    fontFamily: uiFontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.2,
    color: VoxoraColors.textPrimary,
  );

  static const TextStyle titleMedium = TextStyle(
    fontFamily: uiFontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: -0.1,
    color: VoxoraColors.textPrimary,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontFamily: uiFontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: VoxoraColors.textPrimary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: uiFontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: VoxoraColors.textSecondary,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: uiFontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: VoxoraColors.textMuted,
  );

  static const TextStyle labelLarge = TextStyle(
    fontFamily: uiFontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
    color: VoxoraColors.textPrimary,
  );

  static const TextStyle labelMedium = TextStyle(
    fontFamily: uiFontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 0.2,
    color: VoxoraColors.textSecondary,
  );

  static const TextStyle labelSmall = TextStyle(
    fontFamily: uiFontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 0.3,
    color: VoxoraColors.textMuted,
  );

  /// Technical telemetry display (e.g., elapsed timer, large metric readout).
  static const TextStyle monoDisplay = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: -0.5,
    fontFeatures: [FontFeature.tabularFigures()],
    color: VoxoraColors.textPrimary,
  );

  /// Standard monospace readout (e.g., duration, score ratio, session ID).
  static const TextStyle monoMedium = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
    color: VoxoraColors.textPrimary,
  );

  /// Compact monospace metadata (e.g., latency tags, turn indices, timestamps).
  static const TextStyle monoSmall = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 0.2,
    fontFeatures: [FontFeature.tabularFigures()],
    color: VoxoraColors.textMuted,
  );

  static const TextTheme textTheme = TextTheme(
    displaySmall: displaySmall,
    headlineMedium: headlineMedium,
    titleLarge: titleLarge,
    titleMedium: titleMedium,
    bodyLarge: bodyLarge,
    bodyMedium: bodyMedium,
    bodySmall: bodySmall,
    labelLarge: labelLarge,
    labelMedium: labelMedium,
    labelSmall: labelSmall,
  );
}
