import 'package:flutter/material.dart';

import '../../models/agency_intervention.dart';
import '../../shared/planche/planche.dart';

typedef RequestAdvancedFilter = ({
  InterventionPriority? priority,
  bool overdueOnly,
});

/// Feuille « Filtrer les demandes » : priorité et échéance dépassée.
Future<RequestAdvancedFilter?> showRequestFilterSheet(
  BuildContext context,
  RequestAdvancedFilter current,
) => showPlancheSheet<RequestAdvancedFilter>(
  context,
  builder: (_) => _RequestFilterSheet(current),
);

class const _RequestFilterSheet(final RequestAdvancedFilter current)
    extends StatefulWidget {
  @override
  State<_RequestFilterSheet> createState() => _RequestFilterSheetState();
}

class _RequestFilterSheetState() extends State<_RequestFilterSheet> {
  late InterventionPriority? _priority = widget.current.priority;
  late bool _overdue = widget.current.overdueOnly;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PlancheSheetTitle('Filtrer les demandes'),
          PlancheSheetBody(
            children: [
              PlancheField(
                label: 'Priorité',
                stacked: true,
                child: PlancheSegments<InterventionPriority?>(
                  semanticLabel: 'Priorité',
                  selected: _priority,
                  onSelected: (value) => setState(() => _priority = value),
                  options: [
                    (null, 'Toutes'),
                    for (final priority in InterventionPriority.values)
                      (priority, priority.label),
                  ],
                ),
              ),
              PlancheSwitchRow(
                label: 'Échéance dépassée seulement',
                value: _overdue,
                onChanged: (value) => setState(() => _overdue = value),
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: PlancheOutlineButton(
                      label: 'Réinitialiser',
                      onPressed: () => setState(() {
                        _priority = null;
                        _overdue = false;
                      }),
                    ),
                  ),
                  Expanded(
                    child: PlancheButton(
                      label: 'Appliquer',
                      onPressed: () => Navigator.of(context)
                          .pop((priority: _priority, overdueOnly: _overdue)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
