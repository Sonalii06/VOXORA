import 'package:material_ui/material_ui.dart';

import '../../../../core/layout/voxora_breakpoints.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';

/// Lays fields out in one column on phones and two when space allows.
class ProfileFieldGrid extends StatelessWidget {
  const ProfileFieldGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final fieldWidth = width >= VoxoraBreakpoints.medium
            ? ((width - VoxoraSpacing.md) / 2).floorToDouble()
            : width;
        return Wrap(
          spacing: VoxoraSpacing.md,
          runSpacing: VoxoraSpacing.md,
          children: [
            for (final child in children)
              SizedBox(width: fieldWidth, child: child),
          ],
        );
      },
    );
  }
}

class _LabelledField extends StatelessWidget {
  const _LabelledField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(label, style: VoxoraTypography.labelMedium),
        ),
        const SizedBox(height: VoxoraSpacing.xs),
        child,
      ],
    );
  }
}

/// Text input with the label above it, matching the VOXORA profile design.
class ProfileTextField extends StatelessWidget {
  const ProfileTextField({
    super.key,
    this.label,
    this.semanticLabel,
    this.hintText,
    required this.controller,
    this.validator,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.minLines,
    this.maxLines = 1,
    this.maxLength,
  });

  final String? label;

  /// Accessible name when a visible [label] is provided elsewhere.
  final String? semanticLabel;
  final String? hintText;
  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final int? minLines;
  final int maxLines;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final field = Semantics(
      label: semanticLabel ?? label,
      child: TextFormField(
        controller: controller,
        validator: validator,
        style: VoxoraTypography.bodyLarge,
        textCapitalization: textCapitalization,
        autofillHints: autofillHints,
        minLines: minLines,
        maxLines: maxLines,
        maxLength: maxLength,
        textInputAction: maxLines > 1
            ? TextInputAction.newline
            : TextInputAction.next,
        decoration: InputDecoration(
          hintText: hintText,
          errorMaxLines: 2,
          counterStyle: VoxoraTypography.monoSmall,
        ),
      ),
    );

    final visibleLabel = label;
    if (visibleLabel == null) return field;
    return _LabelledField(label: visibleLabel, child: field);
  }
}

/// Optional single choice; the first entry clears the value.
class ProfileDropdown<T extends Object> extends StatelessWidget {
  const ProfileDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<T> options;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final current = value;
    final choices = [
      // Keeps a previously saved value selectable if the options change.
      if (current != null && !options.contains(current)) current,
      ...options,
    ];

    return _LabelledField(
      label: label,
      child: Semantics(
        label: label,
        child: DropdownButtonFormField<T?>(
          initialValue: current,
          isExpanded: true,
          dropdownColor: VoxoraColors.card,
          borderRadius: VoxoraSpacing.borderRadiusSm,
          style: VoxoraTypography.bodyLarge,
          onChanged: onChanged,
          items: [
            DropdownMenuItem<T?>(
              value: null,
              child: Text(
                'Not specified',
                style: VoxoraTypography.bodyMedium.copyWith(
                  color: VoxoraColors.textMuted,
                ),
              ),
            ),
            for (final choice in choices)
              DropdownMenuItem<T?>(
                value: choice,
                child: Text(
                  '$choice',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
