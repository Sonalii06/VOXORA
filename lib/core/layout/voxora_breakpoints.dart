import 'package:material_ui/material_ui.dart';

import '../theme/voxora_spacing.dart';

/// Width thresholds for adapting feature screens to tablet and desktop.
abstract final class VoxoraBreakpoints {
  static const double medium = 600;
  static const double expanded = 900;

  /// Window width from which navigation becomes a permanent sidebar.
  static const double sidebar = 1100;

  /// Page insets that keep content centered within [maxContentWidth].
  static EdgeInsets pageInsets(
    double availableWidth, {
    double maxContentWidth = 1080,
  }) {
    final gutter = (availableWidth - maxContentWidth) / 2;
    return EdgeInsets.symmetric(
      horizontal: gutter > VoxoraSpacing.pagePadding
          ? gutter
          : VoxoraSpacing.pagePadding,
      vertical: VoxoraSpacing.md,
    );
  }
}
