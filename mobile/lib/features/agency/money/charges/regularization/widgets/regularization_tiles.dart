import 'package:flutter/material.dart';

import '../../../../../../core/display/list_display_options.dart';
import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/widgets/compact_row.dart';
import '../../../../../../core/widgets/register_row.dart';
import '../../common/models/charges_choices.dart';
import '../models/exercise.dart';
import '../models/statement_overview.dart';
import '../models/statement_summary.dart';
import 'regularization_text.dart';

Widget exerciseTile(
  BuildContext context,
  Exercise exercise,
  ChargesChoices? choices,
  DisplayMode mode,
  VoidCallback onTap,
) {
  final period = RegularizationText.period(
    exercise.periodStart,
    exercise.periodEnd,
  );
  final property = choices?.propertyName(exercise.propertyId) ?? 'Bien';
  if (mode == DisplayMode.compact) {
    return CompactRow(
      title: property,
      subtitle: period,
      trailing: exercise.status.label,
      onTap: onTap,
    );
  }
  return RegisterRow(
    title: property,
    subtitle: period,
    status: RegularizationText.exerciseStatus(exercise),
    onTap: onTap,
  );
}

Widget statementRowTile(
  BuildContext context,
  StatementRow row,
  DisplayMode mode,
  VoidCallback onTap,
) {
  final owing = row.balance.minor > 0;
  final period = RegularizationText.period(row.periodStart, row.periodEnd);
  if (mode == DisplayMode.compact) {
    return CompactRow(
      title: row.title,
      subtitle: '$period · ${row.state.label}',
      trailing: row.balance.text,
      trailingColor: owing ? context.palette.onDangerSoft : null,
      onTap: onTap,
    );
  }
  return RegisterRow(
    title: row.title,
    amount: row.balance.text,
    subtitle: RegularizationText.joined([
      period,
      row.unitReference,
      row.propertyName,
      row.number,
    ]),
    status: RegularizationText.rowState(row),
    note: row.balance.minor == 0
        ? 'Soldé'
        : owing
        ? 'À payer par le locataire'
        : 'À rendre au locataire',
    onTap: onTap,
  );
}

Widget statementSummaryTile(
  BuildContext context,
  StatementSummary statement,
  String? subtitle,
  VoidCallback onTap,
) => RegisterRow(
  title: statement.title,
  amount: statement.balanceAbsolute.text,
  subtitle: subtitle,
  status: RegularizationText.statementStatus(statement),
  note: statement.balance.minor == 0 ? 'Soldé' : statement.balanceLabel,
  onTap: onTap,
);
