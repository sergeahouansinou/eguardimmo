import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../forms/select_field.dart';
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

bool agendaFiltered(AgendaViewModel viewModel) =>
    viewModel.layer != AgendaLayer.all ||
    viewModel.kind != null ||
    viewModel.mineOnly;

/// Feuille des filtres : calque, type d'événement et « Mes événements ».
Future<void> showAgendaFilters(
  BuildContext context,
  AgendaViewModel viewModel,
) => showAppSheet<void>(
  context,
  builder: (_) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Filtrer l’agenda',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        SelectField<AgendaLayer>(
          label: 'Afficher',
          value: viewModel.layer,
          options: [
            for (final layer in AgendaLayer.values)
              SelectOption(value: layer, label: layer.label),
          ],
          onChanged: (layer) => viewModel.setLayer(layer ?? viewModel.layer),
        ),
        SelectField<EventKind?>(
          label: 'Type d’événement',
          value: viewModel.kind,
          options: [
            const SelectOption(value: null, label: 'Tous types'),
            for (final kind in EventKind.values)
              SelectOption(value: kind, label: kind.label),
          ],
          onChanged: viewModel.setKind,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: viewModel.mineOnly,
          title: const Text('Mes événements'),
          onChanged: (value) => viewModel.setMineOnly(value: value),
        ),
      ],
    ),
  ),
);
