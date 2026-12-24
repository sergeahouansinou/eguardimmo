import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../ui/ag_controls.dart';
import '../../ui/ag_dock.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import '../models/property.dart';
import '../viewmodels/properties_home_viewmodel.dart';

Future<void> showPropertiesFilterSheet(BuildContext context) {
  final model = context.read<PropertiesHomeViewModel>();
  return showAgSheet<void>(
    context,
    builder: (_) => ChangeNotifierProvider.value(
      value: model,
      child: const _FilterContent(),
    ),
  );
}

class const _FilterContent() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<PropertiesHomeViewModel>();
    final filter = model.filter;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Semantics(
            header: true,
            child: Text('Filtrer les propriétés', style: AgText.sheetTitle),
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
                    label: 'Type de site',
                    child: AgSegments<PropertyType?>(
                      label: 'Type de site',
                      options: [
                        (null, 'Tous'),
                        for (final type in PropertyType.values)
                          (type, type.label),
                      ],
                      selected: filter.type,
                      onSelected: (type) => model.update(
                        type == null
                            ? filter.copyWith(clearType: true)
                            : filter.copyWith(type: type),
                      ),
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
