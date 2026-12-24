import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_file_icons.dart';
import '../../org_ui/ag_icon_tile.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/management_report.dart';
import '../models/report_enums.dart';
import '../models/report_format.dart';
import '../models/report_periods.dart';

AgTone reportBadgeTone(ReportStatus status) => switch (status) {
  ReportStatus.published => AgTone.ok,
  ReportStatus.generated => AgTone.info,
  ReportStatus.draft ||
  ReportStatus.superseded ||
  ReportStatus.discarded => AgTone.neutral,
};

String reportShortPeriod(ManagementReport report) {
  final period = ReportPeriod(
    kind: report.periodKind,
    start: report.periodStart,
    end: report.periodEnd,
  );
  return report.periodKind == ReportPeriodKind.monthly
      ? ReportFormat.monthYear(report.periodStart)
      : period.label;
}

String reportRowSubtitle(ManagementReport report) {
  final period = reportShortPeriod(report);
  return switch (report.status) {
    ReportStatus.draft => '$period · à générer',
    ReportStatus.generated => '$period · prêt à publier',
    ReportStatus.published => [
      period,
      ?report.number,
      if (report.firstReadAt != null) 'lu',
    ].join(' · '),
    ReportStatus.superseded => '$period · rectifié',
    ReportStatus.discarded => '$period · abandonné',
  };
}

/// Un compte rendu dans la liste du hub (`.li`) : initiales du mandant,
/// période et état, reversement et statut à droite.
class const HubReportRow({
  super.key,
  required final ManagementReport report,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final name = report.mandantName ?? 'Mandant (brouillon)';
    final payout = report.totals.payout?.text ?? '—';
    final subtitle = reportRowSubtitle(report);
    return Semantics(
      button: true,
      label: '$name, $subtitle, reversement $payout, ${report.status.label}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 62),
          child: Padding(
            padding: AgLayout.rowPadding,
            child: Row(
              spacing: 12,
              children: [
                AgInitials(name: name),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgText.title.copyWith(fontSize: 13),
                      ),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AgText.caption,
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 112),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 3,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          payout,
                          maxLines: 1,
                          style: AgText.amount.copyWith(fontSize: 13),
                        ),
                      ),
                      AgBadge(
                        label: report.status.label,
                        tone: reportBadgeTone(report.status),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Comptes rendus dus : l'invite à créer les brouillons de la période close.
class const HubDueCard({
  super.key,
  required final ReportsDue due,
  required final bool busy,
  required final VoidCallback? onCreate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final count = due.mandants.length;
    final isMonth =
        due.periodStart.day == 1 &&
        DateTime(due.periodStart.year, due.periodStart.month + 1, 0) ==
            due.periodEnd;
    final label = isMonth
        ? Formatters.monthYear(due.periodStart).toLowerCase()
        : Formatters.dateRange(due.periodStart, due.periodEnd);
    return DecoratedBox(
      decoration: agFrame(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              spacing: 12,
              children: [
                const Icon(AgFileIcons.alert, size: 20, color: AgC.warn),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        count == 1
                            ? '1 compte rendu dû'
                            : '$count comptes rendus dus',
                        style: AgText.title,
                      ),
                      Text('Période close : $label', style: AgText.caption),
                    ],
                  ),
                ),
              ],
            ),
            if (onCreate != null)
              AgTextButton(
                label: busy ? 'Création en cours…' : 'Créer les brouillons',
                expanded: true,
                onPressed: busy ? null : onCreate,
              ),
          ],
        ),
      ),
    );
  }
}
