import 'package:flutter/material.dart';

import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../models/case_filter.dart';
import '../models/case_phase.dart';
import '../viewmodels/cases_viewmodel.dart';
import 'field_set.dart';
import 'recovery_controls.dart';

/// Filtres de la liste : phase puis statut. Chaque choix s'applique tout de
/// suite ; « Appliquer » referme la feuille.
class const CaseFilterSheet({
  super.key,
  required final CasesViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final filter = viewModel.filter;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Filtrer les dossiers',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            FieldSet(
              children: [
                FieldBlock(
                  label: 'Phase',
                  child: PillScroller(
                    children: [
                      ChoicePill(
                        label: 'Toutes',
                        selected: filter.phase == null,
                        onSelected: () => viewModel.filterBy(
                          filter.copyWith(clearPhase: true),
                        ),
                      ),
                      for (final phase in CasePhase.values)
                        ChoicePill(
                          label: phase.label,
                          selected: filter.phase == phase,
                          onSelected: () =>
                              viewModel.filterBy(filter.copyWith(phase: phase)),
                        ),
                    ],
                  ),
                ),
                FieldBlock(
                  label: 'Statut',
                  child: PillScroller(
                    children: [
                      for (final status in CaseStatusFilter.values)
                        ChoicePill(
                          label: status.label,
                          selected: filter.status == status,
                          onSelected: () => viewModel.filterBy(
                            filter.copyWith(status: status),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            ActionRow(
              children: [
                AppButton(
                  label: 'Réinitialiser',
                  style: AppButtonStyle.outline,
                  onPressed: () {
                    viewModel.resetFilter();
                    Navigator.of(context).pop();
                  },
                ),
                AppButton(
                  label: 'Appliquer',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
