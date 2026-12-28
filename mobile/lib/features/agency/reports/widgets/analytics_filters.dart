import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../forms/select_field.dart';
import '../models/analytics_period.dart';

class const PeriodChips({
  super.key,
  required final AnalyticsPeriod selected,
  required final ValueChanged<AnalyticsPeriod> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SelectField<AnalyticsPeriod>(
    label: 'Période',
    value: selected,
    onChanged: (period) => onSelected(period!),
    options: [
      for (final period in AnalyticsPeriod.values)
        SelectOption(value: period, label: period.label),
    ],
  );
}

class const FacetChoice({
  required final String id,
  required final String label,
}) {}

/// Filtre à choix unique (mandant, immeuble) : un bouton qui ouvre la liste
/// des valeurs proposées par le serveur pour la période.
class const FacetFilter({
  super.key,
  required final String title,
  required final String allLabel,
  required final List<FacetChoice> choices,
  required final String? selectedId,
  required final ValueChanged<String?> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final current = choices.where((c) => c.id == selectedId).firstOrNull;
    return AppChoiceChip(
      label: current == null
          ? '$title : $allLabel ▾'
          : '$title : ${current.label} ▾',
      selected: current != null,
      onSelected: () => showAppSheet<void>(
        context,
        builder: (sheet) => _FacetSheet(
          title: title,
          allLabel: allLabel,
          choices: choices,
          selectedId: selectedId,
          onPick: (id) {
            Navigator.of(sheet).pop();
            onSelected(id);
          },
        ),
      ),
    );
  }
}

class const _FacetSheet({
  required final String title,
  required final String allLabel,
  required final List<FacetChoice> choices,
  required final String? selectedId,
  required final ValueChanged<String?> onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: AppSpacing.sm),
      _Option(
        label: allLabel,
        selected: selectedId == null,
        onTap: () => onPick(null),
      ),
      for (final choice in choices)
        _Option(
          label: choice.label,
          selected: choice.id == selectedId,
          onTap: () => onPick(choice.id),
        ),
    ],
  );
}

class const _Option({
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
            ),
            if (selected)
              Icon(
                Icons.check_rounded,
                size: AppSpacing.icon,
                color: context.palette.link,
              ),
          ],
        ),
      ),
    ),
  );
}
