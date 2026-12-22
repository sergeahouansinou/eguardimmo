import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/file_sharer.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_support.dart';
import '../../shared/planche/planche.dart';
import '../models/inspection.dart';
import '../models/inspection_commands.dart';
import '../models/inspection_detail.dart';
import '../viewmodels/inspection_report_viewmodel.dart';
import '../widgets/inspection_organization.dart';
import '../widgets/inspection_report_parts.dart';
import '../widgets/inspection_report_sheets.dart';

/// Planche 108 : rapport PDF de l'état des lieux, envoi par e-mail et
/// remarques du locataire.
class const InspectionReportScreen({super.key}) extends StatelessWidget {
  Future<void> _download(BuildContext context, InspectionReport report) async {
    try {
      await context.read<FileSharer>().share(
        report.pdf,
        fileName: report.fileName,
        mimeType: 'application/pdf',
      );
    } on Exception {
      if (context.mounted) {
        showPlancheToast(
          context,
          'Le rapport n’a pas pu être partagé.',
          error: true,
        );
      }
      return;
    }
    if (context.mounted) {
      showPlancheToast(context, 'Téléchargement de ${report.fileName}');
    }
  }

  Future<void> _send(
    BuildContext context,
    InspectionReportViewModel viewModel,
    InspectionReport report,
  ) async {
    final client = report.inspection.client;
    final email = await showSendReportSheet(
      context,
      tenantName: client?.fullName,
      tenantEmail: client?.email,
    );
    if (email == null || !context.mounted) return;
    final result = await viewModel.send(email);
    if (!context.mounted) return;
    _report(context, result, 'Rapport envoyé à $email');
  }

  Future<void> _answer(
    BuildContext context,
    InspectionReportViewModel viewModel,
    String remarkId,
  ) async {
    final input = await showAnswerSheet(context);
    if (input == null || !context.mounted) return;
    final result = await viewModel.answer(
      remarkId,
      RemarkAnswerCommand(answer: input.answer, body: input.body),
    );
    if (!context.mounted) return;
    _report(context, result, 'Réponse envoyée au locataire');
  }

  void _report(BuildContext context, WriteResult result, String success) {
    switch (result) {
      case WriteDone():
        showPlancheToast(context, success);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InspectionReportViewModel>();
    final canManage = canManagePlanning(context);
    final organization = context.watch<InspectionOrganization>().id;
    final report = viewModel.state.dataOrNull;
    final sendable = report != null && !report.preview && canManage;
    return PlanchePage(
      header: PlancheDetailHeader(
        title: report == null
            ? 'Rapport'
            : 'Rapport ${report.inspection.reference}',
        actions: [
          if (report != null)
            PlancheHeaderAction(
              icon: PlancheIcons.downloadDoc,
              tooltip: 'Télécharger le rapport',
              onPressed: () => _download(context, report),
            ),
        ],
      ),
      filters: report == null
          ? null
          : PlancheTabs(
              labels: [
                'Rapport',
                report.openRemarks > 0
                    ? 'Remarques (${report.openRemarks})'
                    : 'Remarques',
              ],
              selectedIndex: viewModel.tab.index,
              onChanged: (index) =>
                  viewModel.selectTab(ReportTab.values[index]),
            ),
      dock: sendable && viewModel.tab == ReportTab.document
          ? PlancheDock(
              primary: PlancheDockButton.primary(
                label: 'Envoyer le rapport par e-mail',
                icon: PlancheIcons.send,
                loading: viewModel.busy,
                onPressed: viewModel.busy
                    ? null
                    : () => _send(context, viewModel, report),
              ),
            )
          : null,
      body: PlanningBody<InspectionReport>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.document,
        builder: (context, report) => PlancheScroll(
          hasDock: sendable && viewModel.tab == ReportTab.document,
          onRefresh: viewModel.load,
          children: switch (viewModel.tab) {
            ReportTab.document => [
              ReportSummaryCard(report),
              ReportPdfFrame(report),
              ReportSignatories(report.inspection.signatories),
            ],
            ReportTab.remarks => _remarks(
              context,
              viewModel,
              report,
              organization,
              canManage,
            ),
          },
        ),
      ),
    );
  }

  List<Widget> _remarks(
    BuildContext context,
    InspectionReportViewModel viewModel,
    InspectionReport report,
    String organization,
    bool canManage,
  ) => [
    PlancheNote(text: _window(report), icon: PlancheIcons.info),
    if (report.remarks.isEmpty)
      const PlancheEmpty(
        title: 'Aucune remarque',
        message: 'Le locataire n’a pas encore formulé de remarque.',
        icon: PlancheIcons.document,
      )
    else
      PlancheRegister(
        children: [
          for (final remark in report.remarks)
            ReportRemarkRow(
              remark: remark,
              organization: organization,
              onReply: canManage
                  ? () => _answer(context, viewModel, remark.id)
                  : null,
            ),
        ],
      ),
  ];

  String _window(InspectionReport report) {
    if (report.inspection.kind == InspectionKind.exit) {
      return 'Le locataire peut commenter l’état de sortie tant que le bail '
          'reste consultable. Les remarques ne modifient pas le PDF.';
    }
    final heating = report.heatingUntil;
    return 'Complément possible jusqu’au '
        '${Formatters.dateLong(report.complementUntil)} (10 jours)'
        '${heating == null ? '' : ', chauffage jusqu’au ${Formatters.dateLong(heating)}'}'
        '. Les remarques ne modifient pas le PDF.';
  }
}
