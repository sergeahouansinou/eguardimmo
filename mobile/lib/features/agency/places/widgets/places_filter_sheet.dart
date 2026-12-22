import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../ui/ag_controls.dart';
import '../../ui/ag_dock.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import '../../units/widgets/ag_lookup_sheet.dart';
import '../models/place_models.dart';
import '../viewmodels/places_home_viewmodel.dart';

Future<void> showPlacesFilterSheet(
  BuildContext context, {
  required List<String> cities,
}) {
  final model = context.read<PlacesHomeViewModel>();
  return showAgSheet<void>(
    context,
    builder: (_) => ChangeNotifierProvider.value(
      value: model,
      child: _FilterContent(cities: cities),
    ),
  );
}

class const _FilterContent({required final List<String> cities})
    extends StatelessWidget {
  Future<void> _pickCity(BuildContext context, PlacesFilter filter) async {
    final model = context.read<PlacesHomeViewModel>();
    final picked = await showAgLookupSheet<String?>(
      context,
      title: 'Ville',
      searchHint: 'Rechercher une ville',
      selected: filter.city,
      options: [
        const AgLookupOption<String?>(value: null, label: 'Toutes'),
        for (final city in cities)
          AgLookupOption<String?>(value: city, label: city),
      ],
    );
    if (picked == null) return;
    model.update(
      picked.value == null
          ? filter.copyWith(clearCity: true)
          : filter.copyWith(city: picked.value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PlacesHomeViewModel>();
    final filter = model.filter;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Semantics(
            header: true,
            child: Text('Filtrer les emplacements', style: AgText.sheetTitle),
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
                    child: AgSegments<PlaceStatusFilter>(
                      label: 'Statut',
                      options: [
                        for (final status in PlaceStatusFilter.values)
                          (status, status.label),
                      ],
                      selected: filter.status,
                      onSelected: (status) =>
                          model.update(filter.copyWith(status: status)),
                    ),
                  ),
                  AgFieldBlock(
                    label: 'Ville',
                    child: AgSelectValue(
                      text: filter.city ?? 'Toutes',
                      placeholder: filter.city == null,
                      chevron: AgIcons.chevronDown,
                      onTap: () => _pickCity(context, filter),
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
