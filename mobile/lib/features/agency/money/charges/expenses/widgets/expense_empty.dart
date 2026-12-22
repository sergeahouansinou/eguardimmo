import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import 'expense_icons.dart';

class const ExpenseEmpty({
  super.key,
  final String title = 'Aucune dépense trouvée',
  final String message = 'Modifiez votre recherche ou vos filtres.',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxl,
        vertical: AppSpacing.huge,
      ),
      child: Semantics(
        container: true,
        child: Column(
          spacing: AppSpacing.sm - 2,
          children: [
            ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.primarySoft,
                ),
                child: SizedBox.square(
                  dimension: 72,
                  child: Icon(ExpenseIcons.empty, size: 32, color: p.primary),
                ),
              ),
            ),
            Text(title, textAlign: TextAlign.center, style: theme.titleMedium),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.bodySmall?.copyWith(color: p.textSubtle),
            ),
          ],
        ),
      ),
    );
  }
}
