import 'package:flutter/material.dart';

import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_style.dart';
import '../models/hub_period.dart';

/// Période des chiffres : libellé du mois ou de la plage, et trois choix.
class const HubPeriodCard({
  super.key,
  required final HubPeriod period,
  required final String label,
  required final ValueChanged<HubPeriod> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text('Période', style: AgText.label.copyWith(fontSize: 12)),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.end,
                style: AgText.title.copyWith(fontSize: 13),
              ),
            ),
          ],
        ),
        AgSegments<HubPeriod>(
          semanticLabel: 'Période des chiffres',
          options: [for (final item in HubPeriod.values) (item, item.label)],
          selected: period,
          onSelected: onSelected,
        ),
      ],
    );
  }
}
