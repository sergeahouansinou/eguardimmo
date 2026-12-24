import 'package:flutter/material.dart';

import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_controls.dart';
import '../../../kit/kit_fields.dart';
import '../../../kit/kit_overlays.dart';
import '../../viewmodels/leases_list_viewmodel.dart';
import 'lease_choice_chip.dart';

/// Feuille « Filtrer les contrats » : le choix s'applique à la liste au fil
/// de la saisie, comme sur la planche.
Future<void> showLeaseFilterSheet(
  BuildContext context,
  LeasesListViewModel viewModel,
) => showKitSheet<void>(
  context,
  builder: (sheetContext) => ListenableBuilder(
    listenable: viewModel,
    builder: (_, _) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitSheetTitle('Filtrer les contrats'),
        Flexible(
          child: KitSheetBody(
            children: [
              KitFieldGroup(
                children: [
                  KitFieldColumn(
                    label: 'Régime du bail',
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 6,
                        children: [
                          for (final regime in LeaseRegimeFilter.values)
                            LeaseChoiceChip(
                              label: regime.label,
                              selected: regime == viewModel.regime,
                              onTap: () => viewModel.applyFilters(
                                regime: regime,
                                archived: viewModel.archived,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: KitSwitchRow(
                      title: 'Afficher les contrats archivés',
                      subtitle: 'Baux terminés et classés',
                      value: viewModel.archived,
                      onChanged: (value) => viewModel.applyFilters(
                        regime: viewModel.regime,
                        archived: value,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Center(
                      child: KitTextButton(
                        label: 'Réinitialiser',
                        onPressed: viewModel.filtersActive
                            ? viewModel.resetFilters
                            : null,
                      ),
                    ),
                  ),
                  Expanded(
                    child: KitButton(
                      label: 'Appliquer',
                      expanded: true,
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  ),
);
