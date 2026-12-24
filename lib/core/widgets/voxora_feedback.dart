import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';
import 'voxora_button.dart';

/// Shows a short confirmation or failure message above the current screen.
void showVoxoraMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: VoxoraColors.card,
        shape: const RoundedRectangleBorder(
          borderRadius: VoxoraSpacing.borderRadiusSm,
          side: BorderSide(
            color: VoxoraColors.border,
            width: VoxoraSpacing.borderWidth,
          ),
        ),
        content: Text(
          message,
          style: VoxoraTypography.bodyMedium.copyWith(
            color: VoxoraColors.textPrimary,
          ),
        ),
      ),
    );
}

/// Asks the user to confirm a destructive action.
///
/// Resolves to `false` when the dialog is dismissed.
Future<bool> showVoxoraConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: VoxoraColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: VoxoraSpacing.borderRadiusMd,
        side: BorderSide(
          color: VoxoraColors.border,
          width: VoxoraSpacing.borderWidth,
        ),
      ),
      title: Text(title, style: VoxoraTypography.titleLarge),
      content: Text(message, style: VoxoraTypography.bodyMedium),
      actions: [
        VoxoraButton(
          label: cancelLabel,
          variant: VoxoraButtonVariant.ghost,
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        VoxoraButton(
          label: confirmLabel,
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
