import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../models/report_detail.dart';
import '../models/report_enums.dart';
import '../models/reports_access.dart';
import 'report_flows.dart';

class const ReportActions({
  super.key,
  required final ReportDetail detail,
  required final ReportsAccess access,
  required final ReportFlows flows,
  required final bool disabled,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final report = detail.report;
    final status = report.status;
    final hasDocument =
        status == ReportStatus.generated ||
        status == ReportStatus.published ||
        status == ReportStatus.superseded;
    final ref = ManagementReportRef(
      id: report.id,
      title: report.title,
      fileName: '${report.number ?? 'projet-compte-rendu'}.pdf',
    );
    final buttons = <Widget>[
      if (hasDocument)
        AppButton(
          label: status == ReportStatus.generated
              ? 'Aperçu du PDF (projet)'
              : 'Voir le PDF',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: () => flows.openPdf(context, ref),
        ),
      if (access.prepare && status == ReportStatus.draft)
        AppButton(
          label: 'Générer',
          expanded: true,
          loading: disabled,
          onPressed: disabled ? null : () => flows.generate(context),
        ),
      if (access.publish && status == ReportStatus.generated)
        AppButton(
          label: 'Publier',
          expanded: true,
          loading: disabled,
          onPressed: disabled ? null : () => flows.publish(context),
        ),
      if (access.publish && status == ReportStatus.generated)
        AppButton(
          label: report.isScheduled
              ? 'Annuler la programmation'
              : 'Programmer la publication',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: disabled
              ? null
              : () => report.isScheduled
                    ? flows.unschedule(context)
                    : flows.schedule(context),
        ),
      if (access.prepare && status.isEditable)
        AppButton(
          label: 'Modifier le contenu',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: disabled ? null : () => flows.edit(context, detail),
        ),
      if (access.publish && status == ReportStatus.published)
        AppButton(
          label: 'Rectifier',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: disabled ? null : () => flows.rectify(context),
        ),
      if (access.canExport && hasDocument)
        AppButton(
          label: 'Exporter les écritures (CSV)',
          style: AppButtonStyle.ghost,
          expanded: true,
          onPressed: () => flows.shareCsv(context, ref),
        ),
      if (access.prepare && status.isEditable)
        AppButton(
          label: 'Abandonner',
          style: AppButtonStyle.dangerOutline,
          expanded: true,
          onPressed: disabled ? null : () => flows.discard(context),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: buttons,
    );
  }
}
