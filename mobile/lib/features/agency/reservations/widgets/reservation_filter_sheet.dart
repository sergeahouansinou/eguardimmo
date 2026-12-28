import 'package:flutter/material.dart';

import '../../forms/select_field.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_fields.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_style.dart';
import '../viewmodels/reservations_viewmodel.dart';

Future<void> showReservationFilterSheet(
  BuildContext context,
  ReservationsViewModel viewModel,
) => showKitSheet<void>(
  context,
  builder: (sheet) => ListenableBuilder(
    listenable: viewModel,
    builder: (_, _) {
      final selected = viewModel.filter.unitRef;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KitSheetTitle('Filtrer les réservations'),
          KitSheetBody(
            children: [
              KitFieldGroup(
                children: [
                  KitFieldColumn(
                    label: 'Hébergement',
                    child: KitPickField(
                      value:
                          viewModel.units
                              .where((unit) => unit.ref == selected)
                              .firstOrNull
                              ?.title ??
                          'Tous',
                      placeholder: 'Tous',
                      trailing: KitIcons.chevronDown,
                      semanticLabel: 'Hébergement',
                      onTap: () async {
                        final picked = await showSelectSheet<String?>(
                          sheet,
                          title: 'Hébergement',
                          selected: selected,
                          options: [
                            const SelectOption(value: null, label: 'Tous'),
                            for (final unit in viewModel.units)
                              SelectOption(value: unit.ref, label: unit.title),
                          ],
                        );
                        if (picked != null) viewModel.setUnit(picked.value);
                      },
                    ),
                  ),
                ],
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: KitTextButton(
                      label: 'Réinitialiser',
                      onPressed: () => viewModel.setUnit(null),
                    ),
                  ),
                  Expanded(
                    child: KitButton(
                      label: 'Appliquer',
                      expanded: true,
                      onPressed: () => Navigator.of(sheet).pop(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
    },
  ),
);
