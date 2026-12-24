import 'package:material_ui/material_ui.dart';

/// Spacing, radius, border, and touch-target tokens using an 8px scale
/// with 4px half-steps.
abstract final class VoxoraSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Minimum interactive touch target recommended for Android mobile UI.
  static const double minTouchTarget = 48;

  /// Standard horizontal page margin on mobile screens.
  static const double pagePadding = 16;

  /// Hairline border width for tonal card and divider separation.
  static const double borderWidth = 1;

  /// Near-square corners: roundness is reserved for dots and pills.
  static const double radiusXs = 1;
  static const double radiusSm = 3;
  static const double radiusMd = 4;
  static const double radiusPill = 9999;

  static const EdgeInsets screenInsets = EdgeInsets.symmetric(
    horizontal: pagePadding,
    vertical: md,
  );

  static const EdgeInsets cardInsets = EdgeInsets.all(md);

  static const BorderRadius borderRadiusXs = BorderRadius.all(
    Radius.circular(radiusXs),
  );
  static const BorderRadius borderRadiusSm = BorderRadius.all(
    Radius.circular(radiusSm),
  );
  static const BorderRadius borderRadiusMd = BorderRadius.all(
    Radius.circular(radiusMd),
  );
  static const BorderRadius borderRadiusPill = BorderRadius.all(
    Radius.circular(radiusPill),
  );
}
