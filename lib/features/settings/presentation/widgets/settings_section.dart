import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/widgets/voxora_choice_chip.dart';
import '../../../../core/widgets/voxora_section_header.dart';

/// Titled group of setting rows separated by hairlines.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VoxoraSectionHeader(title: title, subtitle: subtitle),
        const SizedBox(height: VoxoraSpacing.sm),
        // Material (rather than VoxoraCard) keeps row ink effects visible.
        Material(
          color: VoxoraColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: const RoundedRectangleBorder(
            borderRadius: VoxoraSpacing.borderRadiusMd,
            side: BorderSide(
              color: VoxoraColors.border,
              width: VoxoraSpacing.borderWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const Divider(height: 1),
                child,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Setting with a small set of mutually exclusive options.
class SettingsChoiceRow<T> extends StatelessWidget {
  const SettingsChoiceRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onSelected,
  });

  final IconData icon;
  final String title;
  final T value;
  final List<T> options;
  final String Function(T option) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(VoxoraSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: VoxoraColors.textMuted),
              const SizedBox(width: VoxoraSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: VoxoraTypography.titleMedium.copyWith(fontSize: 13.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.sm),
          Wrap(
            spacing: VoxoraSpacing.xs,
            runSpacing: VoxoraSpacing.xs,
            children: [
              for (final option in options)
                VoxoraChoiceChip(
                  label: labelOf(option),
                  selected: option == value,
                  onTap: () => onSelected(option),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tappable row; a null [onTap] renders it as unavailable.
class SettingsActionTile extends StatelessWidget {
  const SettingsActionTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.isDestructive = false,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool isDestructive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final titleColor = switch ((onTap != null, isDestructive)) {
      (false, _) => VoxoraColors.textMuted,
      (true, true) => VoxoraColors.error,
      (true, false) => VoxoraColors.textPrimary,
    };
    final caption = subtitle;

    return Semantics(
      button: true,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: VoxoraSpacing.minTouchTarget,
          ),
          padding: const EdgeInsets.all(VoxoraSpacing.sm),
          child: Row(
            children: [
              Icon(icon, size: 16, color: titleColor),
              const SizedBox(width: VoxoraSpacing.sm),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: VoxoraTypography.titleMedium.copyWith(
                        fontSize: 13.5,
                        color: titleColor,
                      ),
                    ),
                    if (caption != null)
                      Text(caption, style: VoxoraTypography.bodySmall),
                  ],
                ),
              ),
              if (onTap != null && !isDestructive)
                const Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: VoxoraColors.textMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Non-interactive title, caption, and trailing value.
class SettingsInfoRow extends StatelessWidget {
  const SettingsInfoRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final String title;
  final String subtitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(VoxoraSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: VoxoraTypography.titleMedium.copyWith(fontSize: 13.5),
                ),
                Text(subtitle, style: VoxoraTypography.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: VoxoraSpacing.sm),
          Text(value, style: VoxoraTypography.monoSmall),
        ],
      ),
    );
  }
}
