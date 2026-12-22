import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../ui/ag_controls.dart';
import '../../ui/ag_dock.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import '../models/units_filter.dart';
import '../viewmodels/units_home_viewmodel.dart';
import 'ag_lookup_sheet.dart';

Future<void> showUnitsFilterSheet(
  BuildContext context, {
  required List<({String id, String name})> properties,
}) {
  final model = context.read<UnitsHomeViewModel>();
  return showAgSheet<void>(
    context,
    builder: (_) => ChangeNotifierProvider.value(
      value: model,
      child: _FilterContent(properties: properties),
    ),
  );
}

class const _FilterContent({
  required final List<({String id, String name})> properties,
}) extends StatelessWidget {
  Future<void> _pickProperty(BuildContext context, UnitsFilter filter) async {
    final model = context.read<UnitsHomeViewModel>();
    final picked = await showAgLookupSheet<String?>(
      context,
      title: 'Propriété',
      searchHint: 'Rechercher une propriété',
      selected: filter.propertyId,
      options: [
        const AgLookupOption<String?>(value: null, label: 'Toutes'),
        for (final property in properties)
          AgLookupOption<String?>(value: property.id, label: property.name),
      ],
    );
    if (picked == null) return;
    model.update(
      picked.value == null
          ? filter.copyWith(clearProperty: true)
          : filter.copyWith(propertyId: picked.value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<UnitsHomeViewModel>();
    final filter = model.filter;
    final selected = [
      for (final property in properties)
        if (property.id == filter.propertyId) property.name,
    ].firstOrNull;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Semantics(
            header: true,
            child: Text('Filtrer les unités', style: AgText.sheetTitle),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              AgFormGroup(
                children: [
                  AgFieldBlock(
                    label: 'Statut',
                    child: AgSegments<UnitStatusFilter>(
                      label: 'Statut',
                      options: [
                        for (final status in UnitStatusFilter.values)
                          (status, status.label),
                      ],
                      selected: filter.status,
                      onSelected: (status) =>
                          model.update(filter.copyWith(status: status)),
                    ),
                  ),
                  AgFieldBlock(
                    label: 'Propriété',
                    child: AgSelectValue(
                      text: selected ?? 'Toutes',
                      placeholder: selected == null,
                      chevron: AgIcons.chevronDown,
                      onTap: () => _pickProperty(context, filter),
                    ),
                  ),
                ],
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(40),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: model.reset,
                      child: Text('Réinitialiser', style: AgText.link),
                    ),
                  ),
                  AgDockButton(
                    label: 'Appliquer',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
