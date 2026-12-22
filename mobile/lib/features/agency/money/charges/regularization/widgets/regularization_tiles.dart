import 'package:flutter/material.dart';

import '../../../../../../core/display/list_display_options.dart';
import '../../../../../../core/widgets/compact_row.dart';
import '../../../../../../core/widgets/register_row.dart';
import '../../common/models/charges_choices.dart';
import '../models/exercise.dart';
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
