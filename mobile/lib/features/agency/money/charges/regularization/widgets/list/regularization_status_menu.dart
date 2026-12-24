import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_radius.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../../models/regularization_filters.dart';
import '../shared/regularization_icons.dart';

/// Sélecteur de statut en tête de liste : bouton compact qui ouvre un menu.
class const RegularizationStatusMenu({
  super.key,
  required final RegularizationStatusFilter selected,
  required final ValueChanged<RegularizationStatusFilter> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final active = selected != RegularizationStatusFilter.all;
    final accent = active ? p.primary : p.border;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 168),
      child: Semantics(
        label: 'Filtrer par statut',
        button: true,
        child: PopupMenuButton<RegularizationStatusFilter>(
          tooltip: 'Filtrer par statut',
          position: PopupMenuPosition.under,
          offset: const Offset(0, AppSpacing.xs),
          color: p.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.card,
            side: BorderSide(color: p.border),
          ),
          onSelected: onSelected,
          itemBuilder: (context) => [
            for (final filter in RegularizationStatusFilter.values)
              PopupMenuItem(
                value: filter,
                height: AppSpacing.control + AppSpacing.xs,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        filter.label,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: filter == selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (filter == selected)
                      Icon(
                        RegIcons.check,
                        size: 16,
                        color: p.primary,
                        semanticLabel: 'Sélectionné',
                      ),
                  ],
                ),
              ),
          ],
          child: Container(
            height: AppSpacing.control,
            padding: const EdgeInsets.only(
              left: AppSpacing.md,
              right: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: AppRadius.field,
              border: Border.all(color: accent),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    selected.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: active ? p.link : p.text,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm - 2),
                Icon(
                  RegIcons.chevronDown,
                  size: 13,
                  color: active ? p.primary : p.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
