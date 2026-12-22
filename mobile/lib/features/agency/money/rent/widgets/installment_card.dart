import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/utils/formatters.dart';
import '../models/rent_enums.dart';
import '../models/rent_rows.dart';
import 'reg/reg_parts.dart';
import 'reg/reg_style.dart';
import 'reg/rent_status.dart';
import 'rent_text.dart';

class const InstallmentCard({
  super.key,
  required final InstallmentRow row,
  required final bool canRecord,
  required final VoidCallback onDetail,
  required final VoidCallback onRecord,
  required final VoidCallback? onDownload,
  required final VoidCallback onMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final item = row.installment;
    final title = RentText.period(item.periodStart, item.periodEnd);
    final subtitle = item.isAdjustment
        ? 'Au ${Formatters.dateLong(item.periodEnd)}'
        : Formatters.dateRange(item.periodStart, item.periodEnd);
    final reference = item.receipt?.number ?? item.notice?.number ?? '—';
    final partial = item.status == InstallmentStatus.partiallyPaid;
    return RegCard(
      children: [
        InkWell(
          onTap: onDetail,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: RegText.strong(context)),
                    Text(subtitle, style: RegText.tertiary(context)),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 6,
                  children: [
                    if (item.isOverdue)
                      const BadgeText(label: 'En retard', tone: RegTone.danger),
                    BadgeText(
                      label: item.status.label,
                      tone: item.status.regTone,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Kvr(label: 'Réf.', value: reference),
        Kvr(label: 'Échéance', value: Formatters.dateLong(item.dueDate)),
        Kvr(label: 'Locataire', value: row.tenant),
        Kvr(label: 'Loyer (hors charges)', value: item.rent.text),
        Kvr(label: 'Provision pour charges', value: item.charges.text),
        const RegRule(),
        TotalLine(label: 'Total', amount: item.total.text),
        if (partial && item.paidAmount != null && item.outstanding != null) ...[
          Kvr(
            label: 'Total payé',
            value: item.paidAmount!.text,
            tone: RegTone.success,
          ),
          Kvr(
            label: 'Reste à payer',
            value: item.outstanding!.text,
            tone: RegTone.danger,
          ),
        ],
        QuickActions(
          leading: item.isOverdue ? const LateMark() : null,
          actions: [
            if (item.status.isOpen && canRecord)
              QuickIcon(
                icon: RentIcons.addPayment,
                tooltip: 'Enregistrer un paiement',
                color: RegTone.success.color(context.palette),
                onPressed: onRecord,
              ),
            QuickIcon(
              icon: RentIcons.eye,
              tooltip: 'Voir le détail',
              onPressed: onDetail,
            ),
            QuickIcon(
              icon: RentIcons.download,
              tooltip: onDownload == null
                  ? 'Aucun document émis'
                  : 'Télécharger le PDF',
              onPressed: onDownload,
            ),
            QuickIcon(
              icon: RentIcons.more,
              tooltip: 'Actions pour $title',
              onPressed: onMore,
            ),
          ],
        ),
      ],
    );
  }
}
