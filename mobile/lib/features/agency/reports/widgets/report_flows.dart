import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/documents/document_viewer.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/services/file_sharer.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../models/report_commands.dart';
import '../models/report_detail.dart';
import '../services/reports_service.dart';
import '../viewmodels/report_viewmodel.dart';
import 'report_sheets.dart';

typedef Reporter = Future<bool> Function(
  Future<WriteResult> Function() action,
  String success,
);

/// Actions d'une fiche de compte rendu : saisie dans une feuille, puis
/// confirmation, puis écriture. Chaque action irréversible est confirmée.
class const ReportFlows({
  required final ReportViewModel viewModel,
  required final ReportsService service,
  required final String organization,
  required final Reporter report,
}) {
  Future<void> edit(BuildContext context, ReportDetail detail) async {
    final command = await showAppSheet<UpdateReportCommand>(
      context,
      builder: (_) => ReportContentSheet(
        sections: detail.report.sections.toSet(),
        options: detail.report.options,
        notify: detail.report.notify,
      ),
    );
    if (command == null) return;
    await report(() => viewModel.update(command), 'Compte rendu mis à jour.');
  }

  Future<void> generate(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Générer ce compte rendu ?',
      message: 'Les montants sont calculés et figés d’après les mouvements de la période. Vous pourrez encore le modifier avant de le publier.',
      confirmLabel: 'Générer',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(viewModel.generate, 'Compte rendu généré.');
    }
  }

  Future<void> publish(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Publier ce compte rendu ?',
      message: 'Le mandant y accède dès la publication et le compte rendu n’est plus modifiable : seule une rectification reste possible.',
      confirmLabel: 'Confirmer la publication',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(viewModel.publish, 'Compte rendu publié.');
    }
  }

  Future<void> schedule(BuildContext context) async {
    final now = context.read<AppClock>().now();
    final moment = await showAppSheet<DateTime>(
      context,
      builder: (_) => ScheduleSheet(now: now),
    );
    if (moment == null || !context.mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Programmer la publication ?',
      message: 'Le compte rendu sera publié automatiquement à l’heure choisie, sauf si vous annulez la programmation avant.',
      confirmLabel: 'Confirmer la programmation',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(() => viewModel.schedule(moment), 'Publication programmée.');
    }
  }

  Future<void> unschedule(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Annuler la programmation ?',
      message: 'Le compte rendu reste généré et n’est pas publié.',
      confirmLabel: 'Annuler la programmation',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(viewModel.unschedule, 'Programmation annulée.');
    }
  }

  Future<void> discard(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Abandonner ce compte rendu ?',
      message: 'Le compte rendu est mis de côté et la période peut être reprise. Il reste consultable dans la liste.',
      confirmLabel: 'Abandonner',
    );
    if (confirmed) {
      await report(viewModel.discard, 'Compte rendu abandonné.');
    }
  }

  Future<void> rectify(BuildContext context) async {
    final reason = await showAppSheet<String>(
      context,
      builder: (_) => const RectifySheet(),
    );
    if (reason == null || !context.mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Rectifier ce compte rendu ?',
      message: 'Un nouveau compte rendu est créé à partir de celui-ci ; l’original publié reste conservé et sera remplacé à la publication du rectificatif.',
      confirmLabel: 'Créer le rectificatif',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed) return;
    final done = await report(
      () => viewModel.rectify(reason),
      'Rectificatif créé.',
    );
    final id = viewModel.rectificationId;
    if (done && id != null && context.mounted) {
      await Navigator.pushReplacementNamed<Object?, Object?>(
        context,
        RouteName.agencyReport,
        arguments: ResourceArgs(id),
      );
    }
  }

  Future<void> openPdf(BuildContext context, ManagementReportRef ref) =>
      showDocumentViewer(
        context,
        title: ref.title,
        fileName: ref.fileName,
        load: () => service.pdf(organization, ref.id),
      );

  Future<void> shareCsv(BuildContext context, ManagementReportRef ref) async {
    final sharer = context.read<FileSharer>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await service.linesCsv(organization, ref.id);
      await sharer.share(
        file.bytes,
        fileName: file.fileName ?? '${ref.fileName}.csv',
        mimeType: 'text/csv',
      );
    } on ApiException catch (error) {
      final text = error.code == 'two_factor_required'
          ? 'L’export des écritures exige la double authentification : activez-la depuis votre profil.'
          : ApiErrorText.of(error);
      messenger.showSnackBar(SnackBar(content: Text(text)));
    }
  }
}

class const ManagementReportRef({
  required final String id,
  required final String title,
  required final String fileName,
}) {}
