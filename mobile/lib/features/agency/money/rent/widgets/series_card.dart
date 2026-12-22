import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/action_row.dart';
import '../models/installment_query.dart';
import 'reg/reg_controls.dart';
import 'reg/reg_parts.dart';
import 'reg/reg_style.dart';

class const SeriesCard({
  super.key,
  required final SeriesRow row,
  required final bool canOperate,
  required final bool busy,
  required final VoidCallback onGenerate,
  required final VoidCallback onLease,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final lease = row.lease;
    return Stack(
      children: [
        RegCard(
          children: [
            Row(
              spacing: 10,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: 36,
                    child: Icon(RentIcons.person, size: 18, color: p.primary),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lease.tenantLabel, style: RegText.strong(context)),
                      if (lease.unitLabel case final unit?)
                        Text(
                          unit,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: RegText.tertiary(context),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Kvr(label: 'Bail', value: lease.reference),
            Kvr(label: 'Périodicité', value: lease.periodicityLabel),
            Kvr(
              label: 'Facturation depuis',
              value: Formatters.dateLong(lease.startsOn),
            ),
            Kvr(label: 'Échéances générées', value: '${row.generated}'),
            Kvr(
              label: 'Prochaine échéance',
              value: row.next == null ? '—' : Formatters.dateLong(row.next!),
            ),
            const RegRule(),
            TotalLine(
              label: 'Total / période',
              amount: row.perPeriod?.text ?? '—',
            ),
            const SizedBox(height: 2),
            ActionRow(
              alignment: WrapAlignment.start,
              children: [
                if (!row.stopped && canOperate)
                  RegButton(
                    label: 'Générer',
                    icon: RentIcons.generate,
                    kind: RegButtonKind.text,
                    onPressed: busy ? null : onGenerate,
                  ),
                RegButton(label: 'Voir le bail', onPressed: onLease),
              ],
            ),
          ],
        ),
        if (row.stopped)
          Positioned(
            top: 0,
            right: 0,
            child: Text(
              'Arrêtée',
              style: RegText.badge(context, RegTone.neutral),
            ),
          ),
      ],
    );
  }
}
