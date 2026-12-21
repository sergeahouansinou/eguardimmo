import 'package:flutter/material.dart';

import '../../../../../../core/display/list_display_options.dart';
import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/compact_row.dart';
import '../../../../../../core/widgets/register_row.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../common/models/charges_choices.dart';
import '../../common/models/charges_enums.dart';
import '../../regularization/widgets/regularization_text.dart';
import '../models/expense.dart';
import '../models/expense_overview.dart';
import 'expense_text.dart';

Widget expenseRowTile(
  BuildContext context,
  ExpenseRow row,
  DisplayMode mode,
  VoidCallback onTap,
) {
  final date = Formatters.dateLong(row.date);
  if (mode == DisplayMode.compact) {
    return CompactRow(
      title: row.title,
      subtitle: '$date · ${row.state.label}',
      trailing: row.amount.text,
      trailingColor: row.state == ExpenseState.toApprove
          ? context.palette.onWarningSoft
          : null,
      onTap: onTap,
    );
  }
  final recoverable = row.recoverable;
  return RegisterRow(
    title: row.title,
    amount: row.amount.text,
    subtitle: RegularizationText.joined([
      date,
      row.categoryLabel,
      row.propertyName,
      row.unitReference,
      row.reference,
    ]),
    status: StatusPill(
      label: row.isSupplierInvoice
          ? 'Facture · ${row.state.label}'
          : row.state.label,
      tone: ExpenseText.stateTone(row.state),
    ),
    note: recoverable == null || recoverable.isNone
        ? null
        : 'Récupérable ${recoverable.amount.text}',
    onTap: onTap,
  );
}

Widget expenseTile(
  BuildContext context,
  Expense expense,
  ChargesChoices? choices,
  DisplayMode mode,
  VoidCallback onTap,
) {
  final date = Formatters.dateLong(expense.documentOn);
  if (mode == DisplayMode.compact) {
    return CompactRow(
      title: expense.title,
      subtitle: '$date · ${expense.status.label}',
      trailing: expense.totalGross.text,
      onTap: onTap,
    );
  }
  return RegisterRow(
    title: expense.title,
    amount: expense.totalGross.text,
    subtitle: RegularizationText.joined([
      date,
      choices?.categoryLabel(expense.categoryTermId),
      choices?.propertyName(expense.propertyId),
      expense.reference,
    ]),
    status: StatusPill(
      label: expense.status.label,
      tone: ExpenseText.statusTone(expense.status),
    ),
    note: expense.settlement.label,
    onTap: onTap,
  );
}
