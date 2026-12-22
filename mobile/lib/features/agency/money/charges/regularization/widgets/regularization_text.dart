import 'package:flutter/material.dart';

import '../../../../../../core/state/idempotent_writes.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../common/models/charges_enums.dart';
import '../models/exercise.dart';
import '../models/statement_summary.dart';

abstract final class RegularizationText() {
  static const twoFactorCode = 'charges_two_factor_required';
  static const twoFactorMessage =
      'Cette opération demande la double authentification : activez-la sur votre compte, puis reconnectez-vous.';

  static String period(DateTime start, DateTime endExclusive) =>
      Formatters.dateRange(
        start,
        endExclusive.subtract(const Duration(days: 1)),
      );

  static String periodRange(DateTime start, DateTime endExclusive) =>
      '${Formatters.dateLong(start)} → '
      '${Formatters.dateLong(endExclusive.subtract(const Duration(days: 1)))}';

  static String joined(Iterable<String?> parts) =>
      parts.whereType<String>().where((p) => p.isNotEmpty).join(' · ');

  static PillTone exerciseTone(ExerciseStatus status) => switch (status) {
    ExerciseStatus.draft => PillTone.neutral,
    ExerciseStatus.computed => PillTone.info,
    ExerciseStatus.issuing => PillTone.warning,
    ExerciseStatus.issued => PillTone.success,
    ExerciseStatus.discarded => PillTone.neutral,
  };

  static Widget exerciseStatus(Exercise exercise) => StatusPill(
    label: exercise.status.label,
    tone: exerciseTone(exercise.status),
  );

  static PillTone statementTone(StatementStatus status) => switch (status) {
    StatementStatus.computed => PillTone.info,
    StatementStatus.issued => PillTone.success,
    StatementStatus.failed => PillTone.danger,
    StatementStatus.superseded => PillTone.neutral,
  };

  static Widget statementStatus(StatementSummary statement) => StatusPill(
    label: statement.status.label,
    tone: statementTone(statement.status),
  );

  static String balance(StatementSummary statement) =>
      statement.balance.minor == 0
      ? 'Soldé'
      : '${statement.balanceLabel} : ${statement.balanceAbsolute.text}';

  static PillTone balanceTone(int minor) => minor > 0
      ? PillTone.warning
      : minor < 0
      ? PillTone.info
      : PillTone.success;

  static String weight(int? weight, int? denominator) =>
      weight == null || denominator == null ? '—' : '$weight / $denominator';

  static String refusal(WriteRefused refused) {
    final details = {
      for (final messages in refused.fieldErrors.values) ...messages,
    };
    return [
      refused.message,
      ...details.where((d) => d != refused.message),
    ].join(' ');
  }

  static String? field(WriteRefused? refused, String name) =>
      refused?.fieldErrors[name]?.firstOrNull;
}
