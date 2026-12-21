import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/management_report.dart';
import 'report_presentation.dart';

class const ReportListItem({
  super.key,
  required final ManagementReport report,
  required final DisplayMode mode,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final closing = report.totals.closingBalance;
    return switch (mode) {
      DisplayMode.compact => CompactRow(
        title: reportMandant(report),
        subtitle: reportPeriod(report),
        trailing: closing?.text ?? report.status.label,
        onTap: onTap,
      ),
      _ => RegisterRow(
        title: reportMandant(report),
        amount: closing?.text,
        subtitle: reportPeriod(report),
        status: StatusPill(
          label: report.status.label,
          tone: reportTone(report.status),
        ),
        note: reportNote(report),
        onTap: onTap,
      ),
    };
  }
}
