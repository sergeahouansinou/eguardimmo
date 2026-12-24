import 'package:flutter/material.dart';

import '../../kit/kit_buttons.dart';
import '../../kit/kit_fields.dart';
import '../../kit/kit_overlays.dart';
import '../viewmodels/reservations_viewmodel.dart';
import 'reservation_chip.dart';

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
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 6,
                        children: [
                          ReservationChip(
                            label: 'Tous',
                            selected: selected == null,
                            onTap: () => viewModel.setUnit(null),
                          ),
                          for (final unit in viewModel.units)
                            ReservationChip(
                              label: unit.title,
                              selected: selected == unit.ref,
                              onTap: () => viewModel.setUnit(unit.ref),
                            ),
                        ],
                      ),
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
