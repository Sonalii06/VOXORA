import 'package:material_ui/material_ui.dart';

/// Canonical VOXORA color palette.
///
/// Tonal layering, subtle borders, and pressed/focus states are derived
/// strictly from these tokens without introducing a competing palette.
abstract final class VoxoraColors {
  /// Primary app background canvas.
  static const Color background = Color(0xFF141417);

  /// Navigation chrome (sidebar / mobile bottom bar / app bar surface).
  static const Color sidebar = Color(0xFF1A1A1F);

  /// Secondary structural surface (grouped containers, sheets, inputs).
  static const Color surface = Color(0xFF202026);

  /// Elevated card and interactive surface.
  static const Color card = Color(0xFF282830);

  /// Hairline borders and dividers.
  static const Color border = Color(0xFF32323C);

  /// Primary brand accent.
  static const Color primary = Color(0xFFE86B6B);

  /// Primary accent hover / pressed state.
  static const Color primaryHover = Color(0xFFDC4C4C);

  /// Primary foreground text on dark surfaces.
  static const Color textPrimary = Color(0xFFFAFAFA);

  /// Secondary body and label text.
  static const Color textSecondary = Color(0xFFB4B4BE);

  /// Muted captions, metadata, and inactive icons.
  static const Color textMuted = Color(0xFF858592);

  /// Subtle translucent tint of [primary] for active badges and focus rings.
  static Color get primarySubtle => primary.withValues(alpha: 0.14);

  /// Subtle translucent tint of [primary] for active indicator borders.
  static Color get primaryBorder => primary.withValues(alpha: 0.35);

  /// Restrained shadow color used only where tonal layering needs separation.
  static Color get shadow => Colors.black.withValues(alpha: 0.32);

  /// Foreground color placed on top of [primary] buttons.
  static const Color onPrimary = Color(0xFF141417);

  /// Semantic status colors — used strictly for meaningful status indicators.
  static const Color success = Color(0xFF4ADE80);
  static const Color warning = Color(0xFFF5B041);
  static const Color error = Color(0xFFEF5350);

  static Color get successSubtle => success.withValues(alpha: 0.12);
  static Color get successBorder => success.withValues(alpha: 0.30);

  static Color get warningSubtle => warning.withValues(alpha: 0.12);
  static Color get warningBorder => warning.withValues(alpha: 0.30);

  static Color get errorSubtle => error.withValues(alpha: 0.12);
  static Color get errorBorder => error.withValues(alpha: 0.30);
}
