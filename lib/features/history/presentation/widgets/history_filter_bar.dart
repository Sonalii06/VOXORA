import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/services/interview_models.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/widgets/voxora_choice_chip.dart';
import '../../application/history_filter_controller.dart';

/// Search field, interview-type chips, and status/sort menus for Screen 09.
class HistoryFilterBar extends ConsumerWidget {
  const HistoryFilterBar({
    super.key,
    required this.searchController,
    required this.onClearFilters,
  });

  final TextEditingController searchController;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(historyFilterProvider);
    final controller = ref.read(historyFilterProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: searchController,
          style: VoxoraTypography.bodyLarge,
          textInputAction: TextInputAction.search,
          onChanged: controller.search,
          decoration: InputDecoration(
            hintText: 'Search topic or session ID',
            prefixIcon: const Icon(LucideIcons.search, size: 18),
            suffixIcon: filter.query.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(LucideIcons.x, size: 16),
                    tooltip: 'Clear search',
                    onPressed: () {
                      searchController.clear();
                      controller.search('');
                    },
                  ),
          ),
        ),
        const SizedBox(height: VoxoraSpacing.sm),
        Wrap(
          spacing: VoxoraSpacing.xs,
          runSpacing: VoxoraSpacing.xs,
          children: [
            VoxoraChoiceChip(
              label: 'All types',
              selected: filter.mode == null,
              onTap: () => controller.selectMode(null),
            ),
            for (final mode in InterviewMode.values)
              VoxoraChoiceChip(
                label: mode.label,
                selected: filter.mode == mode,
                onTap: () => controller.selectMode(mode),
              ),
          ],
        ),
        const SizedBox(height: VoxoraSpacing.sm),
        Wrap(
          spacing: VoxoraSpacing.xs,
          runSpacing: VoxoraSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _MenuPill<HistoryStatusFilter>(
              icon: LucideIcons.listFilter,
              tooltip: 'Filter by status',
              value: filter.status,
              options: HistoryStatusFilter.values,
              labelOf: (option) => option.label,
              onSelected: controller.selectStatus,
            ),
            _MenuPill<HistorySort>(
              icon: LucideIcons.arrowUpDown,
              tooltip: 'Sort sessions',
              value: filter.sort,
              options: HistorySort.values,
              labelOf: (option) => option.label,
              onSelected: controller.selectSort,
            ),
            if (filter.isNarrowing)
              TextButton(
                onPressed: onClearFilters,
                child: Text(
                  'Clear filters',
                  style: VoxoraTypography.labelMedium.copyWith(
                    color: VoxoraColors.primary,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Pill-shaped trigger that shows the current choice and opens a menu.
class _MenuPill<T> extends StatelessWidget {
  const _MenuPill({
    required this.icon,
    required this.tooltip,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onSelected,
  });

  final IconData icon;
  final String tooltip;
  final T value;
  final List<T> options;
  final String Function(T option) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      tooltip: tooltip,
      initialValue: value,
      onSelected: onSelected,
      position: PopupMenuPosition.under,
      color: VoxoraColors.card,
      surfaceTintColor: Colors.transparent,
      borderRadius: VoxoraSpacing.borderRadiusSm,
      shape: const RoundedRectangleBorder(
        borderRadius: VoxoraSpacing.borderRadiusSm,
        side: BorderSide(
          color: VoxoraColors.border,
          width: VoxoraSpacing.borderWidth,
        ),
      ),
      itemBuilder: (context) => [
        for (final option in options)
          PopupMenuItem<T>(
            value: option,
            child: Text(
              labelOf(option),
              style: VoxoraTypography.bodyMedium.copyWith(
                color: option == value
                    ? VoxoraColors.primary
                    : VoxoraColors.textPrimary,
              ),
            ),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: VoxoraSpacing.sm),
        decoration: BoxDecoration(
          color: VoxoraColors.surface,
          borderRadius: VoxoraSpacing.borderRadiusSm,
          border: Border.all(
            color: VoxoraColors.border,
            width: VoxoraSpacing.borderWidth,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: VoxoraColors.textMuted),
            const SizedBox(width: VoxoraSpacing.xs),
            Text(labelOf(value), style: VoxoraTypography.labelMedium),
            const SizedBox(width: VoxoraSpacing.xxs),
            const Icon(
              LucideIcons.chevronDown,
              size: 14,
              color: VoxoraColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
