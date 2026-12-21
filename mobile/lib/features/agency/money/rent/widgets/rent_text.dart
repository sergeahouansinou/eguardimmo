import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/rent_enums.dart';

abstract final class RentText() {
  static String period(DateTime start, DateTime end) {
    final lastDay = DateTime(end.year, end.month + 1, 0).day;
    final wholeMonth =
        start.day == 1 &&
        start.year == end.year &&
        start.month == end.month &&
        end.day == lastDay;
    return wholeMonth
        ? Formatters.monthYear(start)
        : Formatters.dateRange(start, end);
  }

  static String joined(Iterable<String?> parts) =>
      parts.whereType<String>().where((part) => part.isNotEmpty).join(' · ');

  static Widget status(InstallmentStatus status, {bool overdue = false}) =>
      StatusPill(
        label: overdue ? '${status.label} · en retard' : status.label,
        tone: overdue ? PillTone.danger : status.tone,
      );
}
