import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_radius.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../shared/regularization_icons.dart';

/// Recherche libre et bouton des filtres, sur une ligne.
class const RegularizationSearchRow({
  super.key,
  required final TextEditingController controller,
  required final ValueChanged<String> onChanged,
  required final ValueChanged<String> onSubmitted,
  required final VoidCallback onOpenFilters,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: AppRadius.field,
      borderSide: BorderSide(color: p.border),
    );
    return Row(
      spacing: AppSpacing.sm,
      children: [
        Expanded(
          child: SizedBox(
            height: AppSpacing.control,
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              style: theme.textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: 'Bien ou locataire…',
                filled: true,
                fillColor: p.surface,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                prefixIcon: Icon(RegIcons.search, size: 18, color: p.textMuted),
                border: border,
                enabledBorder: border,
                focusedBorder: border.copyWith(
                  borderSide: BorderSide(color: p.primary),
                ),
              ),
            ),
          ),
        ),
        Tooltip(
          message: 'Filtres',
          child: Semantics(
            button: true,
            label: 'Filtres',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: AppRadius.field,
              onTap: onOpenFilters,
              child: Container(
                width: AppSpacing.control,
                height: AppSpacing.control,
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: AppRadius.field,
                  border: Border.all(color: p.border),
                ),
                child: Icon(RegIcons.filter, size: 20, color: p.primary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
