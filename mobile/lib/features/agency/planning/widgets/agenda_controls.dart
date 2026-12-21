import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../models/agenda_entry.dart';
import '../models/planning_enums.dart';
import '../viewmodels/agenda_viewmodel.dart';

/// Navigation de période : précédent, libellé, suivant, et retour à
/// aujourd'hui quand la période affichée ne le contient pas.
class const PeriodBar({super.key, required final AgendaViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final period = viewModel.period;
    final scope = period.scope.label.toLowerCase();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        children: [
          AppIconButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Période précédente ($scope)',
            onPressed: () => viewModel.shift(-1),
          ),
          Expanded(
            child: Column(
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    period.label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (!viewModel.isCurrent)
                  AppButton(
                    label: 'Revenir à aujourd’hui',
                    style: AppButtonStyle.ghost,
                    onPressed: viewModel.goToday,
                  ),
              ],
            ),
          ),
          AppIconButton(
            icon: Icons.chevron_right_rounded,
            tooltip: 'Période suivante ($scope)',
            onPressed: () => viewModel.shift(1),
          ),
        ],
      ),
    );
  }
}

/// Calques (tout, événements, visites, tâches), type d'événement et
/// « Mes événements » : une seule ligne défilante.
class const AgendaFilters({super.key, required final AgendaViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.sm,
        AppSpacing.screenGutter,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          ChipRow(
            children: [
              for (final layer in AgendaLayer.values)
                AppChoiceChip(
                  label: layer.label,
                  selected: layer == viewModel.layer,
                  onSelected: () => viewModel.setLayer(layer),
                ),
            ],
          ),
          ChipRow(
            children: [
              AppChoiceChip(
                label: 'Mes événements',
                selected: viewModel.mineOnly,
                onSelected: () =>
                    viewModel.setMineOnly(value: !viewModel.mineOnly),
              ),
              AppChoiceChip(
                label: 'Tous types',
                selected: viewModel.kind == null,
                onSelected: () => viewModel.setKind(null),
              ),
              for (final kind in EventKind.values)
                AppChoiceChip(
                  label: kind.label,
                  selected: viewModel.kind == kind,
                  onSelected: () => viewModel.setKind(kind),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
