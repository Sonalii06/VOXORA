import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';

/// Icon, title, and subtitle row with a trailing switch.
class VoxoraSwitchTile extends StatelessWidget {
  const VoxoraSwitchTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: VoxoraSpacing.sm,
          vertical: VoxoraSpacing.sm,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: value ? VoxoraColors.primary : VoxoraColors.textMuted,
            ),
            const SizedBox(width: VoxoraSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: VoxoraTypography.titleMedium.copyWith(
                      fontSize: 13.5,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: VoxoraTypography.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: VoxoraSpacing.xs),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: VoxoraColors.onPrimary,
              activeTrackColor: VoxoraColors.primary,
              inactiveThumbColor: VoxoraColors.textMuted,
              inactiveTrackColor: VoxoraColors.background,
            ),
          ],
        ),
      ),
    );
  }
}
