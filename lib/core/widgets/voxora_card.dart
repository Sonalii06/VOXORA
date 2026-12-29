import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import 'voxora_motion.dart';

/// Tonal elevation levels matching the canonical VOXORA surface hierarchy.
enum VoxoraSurfaceLevel {
  /// Recessed panel for supporting content.
  surface,

  /// Raised panel for primary content.
  card,
}

/// Groups related content.
///
/// Only things that can be tapped, or that call for attention with a border
/// color or fill, are drawn as boxes. Everything else is an open section
/// under a rule, so pages do not turn into stacks of cards.
class VoxoraCard extends StatefulWidget {
  const VoxoraCard({
    super.key,
    required this.child,
    this.padding = VoxoraSpacing.cardInsets,
    this.level = VoxoraSurfaceLevel.card,
    this.borderColor,
    this.fill,
    this.borderRadius = VoxoraSpacing.borderRadiusMd,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoxoraSurfaceLevel level;
  final Color? borderColor;

  /// Overrides the [level] background, for one featured panel per screen.
  final Color? fill;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;

  @override
  State<VoxoraCard> createState() => _VoxoraCardState();
}

class _VoxoraCardState extends State<VoxoraCard> {
  bool _isActive = false;

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    final background =
        widget.fill ??
        switch (widget.level) {
          VoxoraSurfaceLevel.surface => VoxoraColors.surface,
          VoxoraSurfaceLevel.card => VoxoraColors.card,
        };
    final border = Border.all(
      color: _isActive
          ? VoxoraColors.primary
          : widget.borderColor ?? VoxoraColors.border,
      width: VoxoraSpacing.borderWidth,
    );

    if (onTap == null && widget.fill == null && widget.borderColor == null) {
      final insets = widget.padding.resolve(Directionality.of(context));
      return Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: VoxoraColors.border)),
        ),
        padding: EdgeInsets.only(top: insets.top, bottom: insets.bottom),
        child: widget.child,
      );
    }

    if (onTap == null) {
      return Container(
        decoration: BoxDecoration(
          color: background,
          borderRadius: widget.borderRadius,
          border: border,
        ),
        padding: widget.padding,
        child: widget.child,
      );
    }

    return PressScale(
      child: Material(
        color: background,
        borderRadius: widget.borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onHover: (value) => setState(() => _isActive = value),
          onFocusChange: (value) => setState(() => _isActive = value),
          borderRadius: widget.borderRadius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            decoration: BoxDecoration(
              borderRadius: widget.borderRadius,
              border: border,
            ),
            padding: widget.padding,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
