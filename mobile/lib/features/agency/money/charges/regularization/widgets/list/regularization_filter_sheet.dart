import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_spacing.dart';
import '../../../../../../../core/widgets/app_button.dart';
import '../../../../../../../core/widgets/app_sheet.dart';
import '../../models/regularization_filters.dart';
import '../../viewmodels/statements_overview_viewmodel.dart';
import '../shared/reg_segments.dart';

/// Feuille « Filtrer les régularisations » : le résultat et l'exercice
/// s'appliquent dès le toucher, « Appliquer » referme la feuille.
Future<void> showRegularizationFilters(
  BuildContext context,
  StatementsOverviewViewModel viewModel,
) => showAppSheet<void>(
  context,
  builder: (_) => _FilterSheet(viewModel: viewModel),
);

class const _FilterSheet({required final StatementsOverviewViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      final theme = Theme.of(context);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Filtrer les régularisations',
              style: theme.textTheme.titleLarge,
            ),
          ),
          Text('Résultat', style: theme.textTheme.labelLarge),
          RegSegments<BalanceKind>(
            semanticLabel: 'Résultat',
            options: [
              for (final kind in BalanceKind.values) (kind, kind.label),
            ],
            selected: viewModel.kind,
            onChanged: viewModel.selectKind,
          ),
          if (viewModel.years.isNotEmpty) ...[
            Text('Exercice', style: theme.textTheme.labelLarge),
            RegSegments<int>(
              semanticLabel: 'Exercice',
              options: [for (final year in viewModel.years) (year, '$year')],
              selected: viewModel.year,
              onChanged: viewModel.selectYear,
            ),
          ],
          Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: AppButton(
                  label: 'Réinitialiser',
                  style: AppButtonStyle.outline,
                  expanded: true,
                  onPressed: viewModel.resetFilters,
                ),
              ),
              Expanded(
                child: AppButton(
                  label: 'Appliquer',
                  expanded: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
}
