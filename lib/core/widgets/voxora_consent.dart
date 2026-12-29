import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/config/app_constants.dart';
import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';

/// Checkbox with a plain statement and links to the full documents.
class VoxoraConsentTile extends StatelessWidget {
  const VoxoraConsentTile({
    super.key,
    required this.text,
    required this.value,
    required this.onChanged,
  });

  final String text;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget link(String label, String route) => TextButton(
      onPressed: () => context.push(route),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: VoxoraSpacing.xs),
      ),
      child: Text(
        label,
        style: VoxoraTypography.labelMedium.copyWith(
          color: VoxoraColors.textPrimary,
          decoration: TextDecoration.underline,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
            value: value,
            onChanged: (checked) => onChanged(checked ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            checkColor: VoxoraColors.onPrimary,
            activeColor: VoxoraColors.primary,
            title: Text(text, style: VoxoraTypography.bodyMedium),
          ),
        ),
        Wrap(
          children: [
            link('Privacy policy', AppRoutes.privacy),
            link('Terms', AppRoutes.terms),
          ],
        ),
      ],
    );
  }
}
