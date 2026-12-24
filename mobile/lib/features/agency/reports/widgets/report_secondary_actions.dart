import 'package:flutter/material.dart';

import '../../org_ui/ag_buttons.dart';
import '../models/report_detail.dart';
import '../models/report_enums.dart';
import '../models/reports_access.dart';
import 'report_flows.dart';

/// Les actions d'un compte rendu autres que son action principale : aperçu,
/// programmation, modification, rectification, abandon. Chacune est montrée
/// selon les droits lus sur le serveur, qui reste seul juge.
class const ReportSecondaryActions({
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
    final actions = <Widget>[
      if (hasDocument)
        AgTextButton(
          label: status == ReportStatus.generated
              ? 'Aperçu du PDF (projet)'
              : 'Voir le PDF',
          onPressed: () => flows.openPdf(context, ref),
        ),
      if (access.publish && status == ReportStatus.generated)
        AgTextButton(
          label: report.isScheduled
              ? 'Annuler la programmation'
              : 'Programmer la publication',
          onPressed: disabled
              ? null
              : () => report.isScheduled
                    ? flows.unschedule(context)
                    : flows.schedule(context),
        ),
      if (access.prepare && status.isEditable)
        AgTextButton(
          label: 'Modifier le contenu',
          onPressed: disabled ? null : () => flows.edit(context, detail),
        ),
      if (access.publish && status == ReportStatus.published)
        AgTextButton(
          label: 'Rectifier',
          onPressed: disabled ? null : () => flows.rectify(context),
        ),
      if (access.prepare && status.isEditable)
        AgTextButton(
          label: 'Abandonner',
          danger: true,
          onPressed: disabled ? null : () => flows.discard(context),
        ),
    ];
    if (actions.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 8, runSpacing: 0, children: actions);
  }
}
