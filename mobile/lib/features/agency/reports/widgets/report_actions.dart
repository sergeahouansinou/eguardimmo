import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/action_row.dart';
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
    final danger = context.palette.onDangerSoft;
    Widget link(String label, VoidCallback? onPressed, {bool risky = false}) =>
        TextButton(
          style: risky ? TextButton.styleFrom(foregroundColor: danger) : null,
          onPressed: onPressed,
          child: Text(label),
        );
    final primary = <Widget>[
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
    ];
    final others = <Widget>[
      if (hasDocument)
        link(
          status == ReportStatus.generated
              ? 'Aperçu du PDF (projet)'
              : 'Voir le PDF',
          () => flows.openPdf(context, ref),
        ),
      if (access.publish && status == ReportStatus.generated)
        link(
          report.isScheduled
              ? 'Annuler la programmation'
              : 'Programmer la publication',
          disabled
              ? null
              : () => report.isScheduled
                    ? flows.unschedule(context)
                    : flows.schedule(context),
        ),
      if (access.prepare && status.isEditable)
        link(
          'Modifier le contenu',
          disabled ? null : () => flows.edit(context, detail),
        ),
      if (access.publish && status == ReportStatus.published)
        link('Rectifier', disabled ? null : () => flows.rectify(context)),
      if (access.canExport && hasDocument)
        link(
          'Exporter les écritures (CSV)',
          () => flows.shareCsv(context, ref),
        ),
      if (access.prepare && status.isEditable)
        link(
          'Abandonner',
          disabled ? null : () => flows.discard(context),
          risky: true,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        ...primary,
        if (others.isNotEmpty) ActionRow(children: others),
      ],
    );
  }
}
