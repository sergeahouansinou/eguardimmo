import 'package:flutter/material.dart';

import '../../../org_ui/ag_buttons.dart';
import '../../../org_ui/ag_fields.dart';
import '../../../org_ui/ag_overlays.dart';
import '../models/bank_enums.dart';
import '../models/line_filter.dart';
import 'bank_format.dart';

/// Feuille « Filtrer les mouvements » : sens puis période. « Réinitialiser »
/// renvoie aussi le statut à « Tous » ; le compte et le relevé sont conservés.
Future<LineFilter?> showLineFilterSheet(
  BuildContext context, {
  required LineFilter filter,
  required DateTime now,
}) => showAgSheet<LineFilter>(
  context,
  builder: (_) => _FilterForm(filter: filter, now: now),
);

class const _FilterForm({
  required final LineFilter filter,
  required final DateTime now,
}) extends StatefulWidget {
  @override
  State<_FilterForm> createState() => _FilterFormState();
}

class _FilterFormState() extends State<_FilterForm> {
  late Direction? _direction = widget.filter.direction;
  late LinePeriod _period = widget.filter.period;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AgSheetTitle(title: 'Filtrer les mouvements'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              AgFieldSet(
                children: [
                  AgFieldRow(
                    label: 'Sens',
                    stacked: true,
                    child: AgSegments<Direction?>(
                      semanticLabel: 'Sens',
                      options: const [
                        (null, 'Tous'),
                        (Direction.credit, 'Encaissements'),
                        (Direction.debit, 'Décaissements'),
                      ],
                      selected: _direction,
                      onSelected: (value) => setState(() => _direction = value),
                    ),
                  ),
                  AgFieldRow(
                    label: 'Période',
                    stacked: true,
                    child: AgSegments<LinePeriod>(
                      semanticLabel: 'Période',
                      options: [
                        (LinePeriod.month, monthName(widget.now)),
                        (LinePeriod.quarter, '3 mois'),
                        (LinePeriod.all, 'Tout'),
                      ],
                      selected: _period,
                      onSelected: (value) => setState(() => _period = value),
                    ),
                  ),
                ],
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: AgTextButton(
                      label: 'Réinitialiser',
                      expanded: true,
                      onPressed: () => Navigator.of(context).pop(
                        widget.filter.copyWith(
                          tab: LineTab.all,
                          direction: () => null,
                          period: LinePeriod.all,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: AgButton(
                      label: 'Appliquer',
                      onPressed: () => Navigator.of(context).pop(
                        widget.filter.copyWith(
                          direction: () => _direction,
                          period: _period,
                        ),
                      ),
                    ),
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
