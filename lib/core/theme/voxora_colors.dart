import 'package:material_ui/material_ui.dart';

/// Canonical VOXORA color palette.
///
/// Tonal layering, subtle borders, and pressed/focus states are derived
/// strictly from these tokens without introducing a competing palette.
abstract final class VoxoraColors {
  /// Primary app background canvas.
  static const Color background = Color(0xFF090909);

  /// Navigation chrome (sidebar / mobile bottom bar / app bar surface).
  static const Color sidebar = Color(0xFF0C0C0C);

  /// Secondary structural surface (grouped containers, sheets, inputs).
  static const Color surface = Color(0xFF111111);

  /// Elevated card and interactive surface.
  static const Color card = Color(0xFF161616);

  /// Hairline borders and dividers.
  static const Color border = Color(0xFF292929);

  /// Primary brand accent.
  static const Color primary = Color(0xFFFF3038);

  /// Primary accent hover / pressed state.
  static const Color primaryHover = Color(0xFFFF535B);

  /// Deep brand red for pressed fills and unlit accent dots.
  static const Color primaryDeep = Color(0xFFB51220);

  /// Raised borders: hovered panels and structural grid marks.
  static const Color borderStrong = Color(0xFF454549);

  /// Unlit dots in meters, waveforms, and glyphs.
  static const Color dotOff = Color(0xFF262626);

  /// Background dot grid.
  static const Color dotGrid = Color(0xFF1B1B1B);

  /// Primary foreground text on dark surfaces.
  static const Color textPrimary = Color(0xFFFFFFFF);

  /// Secondary body and label text.
  static const Color textSecondary = Color(0xFFA1A1AA);

  /// Muted captions, metadata, and inactive icons. Kept above 4.5:1 on cards.
  static const Color textMuted = Color(0xFF85858F);

  /// Subtle translucent tint of [primary] for active badges and focus rings.
  static Color get primarySubtle => primary.withValues(alpha: 0.14);

  /// Subtle translucent tint of [primary] for active indicator borders.
  static Color get primaryBorder => primary.withValues(alpha: 0.35);

  /// Restrained shadow color used only where tonal layering needs separation.
  static Color get shadow => Colors.black.withValues(alpha: 0.32);

  /// Foreground color placed on top of [primary] buttons.
  static const Color onPrimary = Color(0xFF090909);

  /// Semantic status colors — used strictly for meaningful status indicators.
  static const Color success = Color(0xFF7CE2A0);
  static const Color warning = Color(0xFFFFC55C);

  /// Orange rather than red, so an error never reads as a brand accent.
  static const Color error = Color(0xFFFF8A5C);

  static Color get successSubtle => success.withValues(alpha: 0.12);
  static Color get successBorder => success.withValues(alpha: 0.30);

  static Color get warningSubtle => warning.withValues(alpha: 0.12);
  static Color get warningBorder => warning.withValues(alpha: 0.30);

  static Color get errorSubtle => error.withValues(alpha: 0.12);
  static Color get errorBorder => error.withValues(alpha: 0.30);
}
