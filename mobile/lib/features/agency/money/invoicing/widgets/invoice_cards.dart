import 'package:flutter/material.dart';

import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/invoice_row.dart';
import 'invoice_labels.dart';

/// Ligne d'une pièce dans la liste, adaptée au mode d'affichage choisi.
class const InvoiceRowTile({
  super.key,
  required final InvoiceRow row,
  required final DisplayMode mode,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final outstanding = row.outstanding;
    final owed = outstanding != null && outstanding.minor > 0;
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: '${row.title} · ${row.recipientLabel}',
        subtitle: row.statusLabel,
        trailing: row.totalGross.text,
        trailingColor: owed ? context.palette.onDangerSoft : null,
        onTap: onTap,
        semanticLabel:
            '${row.title}, ${row.recipientLabel}, ${row.totalGross.text}',
      );
    }
    return RegisterRow(
      title: row.title,
      amount: row.totalGross.text,
      subtitle: [
        row.recipientLabel,
        ?row.subject,
        if (row.dueOn case final due?)
          'échéance ${Formatters.dateLong(due)}'
        else if (row.issuedOn case final issued?)
          'émise le ${Formatters.dateLong(issued)}',
      ].join(' · '),
      status: StatusPill(
        label: row.statusLabel,
        tone: InvoiceLabels.rowTone(row),
      ),
      note: owed ? 'Reste dû ${outstanding.text}' : null,
      onTap: onTap,
    );
  }
}
