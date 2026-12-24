import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../models/debtor_account.dart';
import '../models/recovery_case.dart';
import 'debt_widgets.dart';
import 'framed.dart';
import 'recovery_controls.dart';
import 'recovery_icons.dart';
import 'recovery_style.dart';

String _itemTitle({
  required bool isInvoice,
  required String? reference,
  required DateTime? periodStart,
  required DateTime dueDate,
}) {
  if (isInvoice) {
    return reference == null || reference.isEmpty
        ? 'Facture'
        : 'Facture · $reference';
  }
  final day = periodStart ?? dueDate;
  final month = DateFormat.MMMM(Formatters.locale).format(day);
  final elided = 'aeiouyéèêh'.contains(month[0]);
  return 'Loyer ${elided ? 'd’' : 'de '}$month ${day.year}';
}

String caseItemTitle(CaseItem item) => _itemTitle(
  isInvoice: item.isInvoice,
  reference: item.reference,
  periodStart: item.periodStart,
  dueDate: item.dueDate,
);

String caseReceivableTitle(Receivable receivable) => _itemTitle(
  isInvoice: receivable.isInvoice,
  reference: receivable.reference,
  periodStart: receivable.periodStart,
  dueDate: receivable.dueDate,
);

class const NotesBlock({super.key, required final List<RecoveryAct> notes})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) {
      return Text('Aucune note', style: RecoveryText.muted(context));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        for (final note in notes)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                recoveryDay(note.performedOn),
                style: RecoveryText.faint(context),
              ),
              Text(note.note ?? '', style: RecoveryText.body(context)),
            ],
          ),
      ],
    );
  }
}

class const ItemsBlock({
  super.key,
  required final List<CaseItem> items,
  required final DateTime? today,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (items.isEmpty) {
      return Text(
        'Aucune créance dans ce dossier.',
        style: RecoveryText.muted(context),
      );
    }
    return FramedRows(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        caseItemTitle(item),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: RecoveryText.strongSmall(context),
                      ),
                      Text(_sub(item), style: RecoveryText.faint(context)),
                    ],
                  ),
                ),
                amountText(
                  context,
                  (item.outstanding ?? item.amountDueAtInclusion).text,
                  color: p.onDangerSoft,
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _sub(CaseItem item) {
    final reference = today;
    final days = reference == null
        ? 0
        : DateTime.utc(reference.year, reference.month, reference.day)
              .difference(
                DateTime.utc(
                  item.dueDate.year,
                  item.dueDate.month,
                  item.dueDate.day,
                ),
              )
              .inDays;
    return [
      'Échue le ${recoveryDay(item.dueDate)}',
      if (days > 0) daysLate(days),
    ].join(' · ');
  }
}

class const HistoryBlock({super.key, required final List<RecoveryAct> acts})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (acts.isEmpty) {
      return Text(
        'Aucune action enregistrée.',
        style: RecoveryText.muted(context),
      );
    }
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final act in acts)
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.primary.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      RecoveryIcons.actions,
                      size: 16,
                      color: p.onPrimarySoft,
                    ),
                  ),
                ),
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: AppSpacing.sm,
                          children: [
                            Text(
                              actLabel(act.type),
                              style: RecoveryText.strongSmall(context),
                            ),
                            Text(
                              recoveryDay(act.performedOn),
                              style: RecoveryText.faint(context),
                            ),
                          ],
                        ),
                        if (act.note case final note? when note.isNotEmpty)
                          Text(note, style: RecoveryText.muted(context)),
                        if (act.reference case final ref? when ref.isNotEmpty)
                          Text('Réf. $ref', style: RecoveryText.faint(context)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
