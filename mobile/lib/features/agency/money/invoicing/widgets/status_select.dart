import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_radius.dart';
import '../../../../../core/theme/app_spacing.dart';
import 'invoicing_icons.dart';

/// Filtre de statut d'une liste : bouton à l'étiquette de la valeur choisie,
/// menu déroulant à une entrée par statut (la première vaut « aucun filtre »).
class const StatusSelect<T>({
  super.key,
  required final List<(String, T)> options,
  required final T selected,
  required final ValueChanged<T> onChanged,
  final String semanticLabel = 'Filtrer par statut',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final index = options.indexWhere((option) => option.$2 == selected);
    final label = options[index < 0 ? 0 : index].$1;
    final active = index > 0;
    return PopupMenuButton<T>(
      tooltip: semanticLabel,
      initialValue: selected,
      onSelected: onChanged,
      position: PopupMenuPosition.under,
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: p.border),
      ),
      itemBuilder: (_) => [
        for (final (text, value) in options)
          PopupMenuItem<T>(
            value: value,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: value == selected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: value == selected ? p.link : p.text,
                    ),
                  ),
                ),
                Icon(
                  InvoicingIcons.check,
                  size: 16,
                  color: value == selected ? p.link : Colors.transparent,
                ),
              ],
            ),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.control,
          maxWidth: 168,
        ),
        padding: const EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: active ? p.link : p.borderStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: active ? p.link : p.text,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm - AppSpacing.xxs),
            Icon(InvoicingIcons.chevronDown, size: 13, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}
