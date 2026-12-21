import 'package:flutter/material.dart';

import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/rent_overview.dart';
import '../models/rent_receipt.dart';
import '../models/rent_rows.dart';
import 'rent_text.dart';

Widget overviewTile(
  BuildContext context,
  OverviewRow row,
  DisplayMode mode,
  VoidCallback onTap,
) {
  final owing = row.outstanding.minor > 0;
  final title = row.tenantName ?? 'Locataire non renseigné';
  final period = RentText.period(row.periodStart, row.periodEnd);
  if (mode == DisplayMode.compact) {
    return CompactRow(
      title: title,
      subtitle: '$period · ${row.status.label}',
      trailing: (owing ? row.outstanding : row.total).text,
      trailingColor: owing ? context.palette.onDangerSoft : null,
      onTap: onTap,
    );
  }
  return RegisterRow(
    title: title,
    amount: row.total.text,
    subtitle: RentText.joined([period, row.unitLabel, row.leaseReference]),
    status: RentText.status(row.status, overdue: row.isOverdue),
    note: owing ? 'Reste ${row.outstanding.text}' : null,
    onTap: onTap,
  );
}

Widget installmentTile(
  BuildContext context,
  InstallmentRow row,
  DisplayMode mode,
  VoidCallback onTap,
) {
  final item = row.installment;
  final period = RentText.period(item.periodStart, item.periodEnd);
  final outstanding = item.outstanding;
  final owing = outstanding != null && outstanding.minor > 0;
  if (mode == DisplayMode.compact) {
    return CompactRow(
      title: row.tenant,
      subtitle: '$period · ${item.status.label}',
      trailing: (owing ? outstanding : item.total).text,
      trailingColor: owing ? context.palette.onDangerSoft : null,
      onTap: onTap,
    );
  }
  return RegisterRow(
    title: row.tenant,
    amount: item.total.text,
    subtitle: RentText.joined([
      period,
      row.unit,
      item.notice?.number ?? 'Avis non émis',
      'Échéance ${Formatters.dateLong(item.dueDate)}',
    ]),
    status: RentText.status(item.status, overdue: item.isOverdue),
    note: owing ? 'Reste ${outstanding.text}' : null,
    onTap: onTap,
  );
}

Widget paymentTile(
  BuildContext context,
  PaymentRow row,
  DisplayMode mode,
  VoidCallback onTap,
) {
  final payment = row.payment;
  final cancelled = payment.isCancelled;
  if (mode == DisplayMode.compact) {
    return CompactRow(
      title: row.tenant,
      subtitle:
          '${payment.method.label} · ${Formatters.dateLong(payment.receivedOn)}',
      trailing: payment.amount.text,
      trailingColor: cancelled ? context.palette.textMuted : null,
      onTap: onTap,
    );
  }
  return RegisterRow(
    title: row.tenant,
    amount: payment.amount.text,
    subtitle: RentText.joined([
      payment.method.label,
      payment.reference ?? 'Sans référence',
      row.unit,
    ]),
    status: StatusPill(
      label: cancelled ? 'Annulé' : 'Enregistré',
      tone: payment.status.tone,
    ),
    note: 'Reçu le ${Formatters.dateLong(payment.receivedOn)}',
    onTap: onTap,
  );
}

Widget receiptTile(
  BuildContext context,
  RentReceipt receipt,
  DisplayMode mode,
  VoidCallback onTap,
) {
  final period = receipt.periodStart == null || receipt.periodEnd == null
      ? null
      : RentText.period(receipt.periodStart!, receipt.periodEnd!);
  if (mode == DisplayMode.compact) {
    return CompactRow(
      title: receipt.tenantLabel,
      subtitle: RentText.joined([receipt.number, period]),
      trailing: receipt.total.text,
      trailingColor: receipt.isVoid ? context.palette.textMuted : null,
      onTap: onTap,
    );
  }
  return RegisterRow(
    title: receipt.tenantLabel,
    amount: receipt.total.text,
    subtitle: RentText.joined([receipt.number, period, receipt.unitLabel]),
    status: StatusPill(
      label: receipt.isVoid ? 'Annulée' : 'Valide',
      tone: receipt.isVoid ? PillTone.neutral : PillTone.success,
    ),
    note: 'Émise le ${Formatters.dateLong(receipt.issuedOn)}',
    onTap: onTap,
  );
}
