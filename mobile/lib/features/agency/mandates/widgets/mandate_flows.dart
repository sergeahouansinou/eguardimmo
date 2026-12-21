import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/documents/document_viewer.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../models/mandate.dart';
import '../models/mandate_commands.dart';
import '../models/mandate_detail.dart';
import '../models/mandate_documents.dart';
import '../models/mandate_options.dart';
import '../models/mandate_terms.dart';
import '../services/mandate_files_service.dart';
import '../viewmodels/mandants_viewmodels.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import '../viewmodels/mandate_viewmodel.dart';
import 'amend_sheet.dart';
import 'lifecycle_sheets.dart';
import 'option_picker.dart';
import 'share_sheet.dart';
import 'termination_preview_sheet.dart';

typedef ReportWrite = Future<bool> Function(
  Future<WriteResult> Function() action,
  String success,
);

typedef PreviewFactory = TerminationPreviewViewModel Function(
  DateTime noticeGivenOn,
  DateTime effectiveOn,
);

/// Chaque écriture suit le même parcours : saisie éventuelle, fenêtre de
/// confirmation qui résume ce qui sera fait, puis envoi. Annuler la saisie ou
/// la confirmation n'envoie aucune requête. Après un succès, [onWritten]
/// recharge les parties de la fiche (demande de fin, pièces, historique).
class const MandateFlows({
  required final MandateViewModel mandate,
  required final MandateEndRequestViewModel endRequest,
  required final MandateDocumentsViewModel documents,
  required final MandateFilesViewModel files,
  required final MandateFilesService filesService,
  required final SearchOptionsViewModel<UnitOption> units,
  required final PreviewFactory preview,
  required final String organization,
  required final ReportWrite report,
  required final VoidCallback onWritten,
}) {
  Future<void> _run(
    Future<WriteResult> Function() action,
    String success,
  ) async {
    if (await report(action, success)) onWritten();
  }

  Future<void> _confirmed(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required Future<WriteResult> Function() action,
    required String success,
    bool destructive = false,
  }) async {
    final confirmed = await confirmAction(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      keepLabel: 'Revenir',
      destructive: destructive,
    );
    if (confirmed) await _run(action, success);
  }

  Future<void> activate(BuildContext context) async {
    await files.load();
    if (!context.mounted) return;
    final command = await showAppSheet<ActivateCommand>(
      context,
      builder: (_) => ActivateSheet(files: files),
    );
    if (command == null || !context.mounted) return;
    await _confirmed(
      context,
      title: 'Activer ce mandat ?',
      message:
          'Signé le ${Formatters.dateLong(command.signedOn)}. Il couvre ses lots : aucun autre mandat de l’agence ne pourra les couvrir sur la même période.',
      confirmLabel: 'Activer le mandat',
      action: () => mandate.activate(command),
      success: 'Mandat activé.',
    );
  }

  Future<void> suspend(BuildContext context) => _confirmed(
    context,
    title: 'Suspendre ce mandat ?',
    message: 'Le mandat reste en vigueur mais l’agence cesse d’agir pour le mandant. Vous pourrez le reprendre à tout moment.',
    confirmLabel: 'Suspendre le mandat',
    action: mandate.suspend,
    success: 'Mandat suspendu.',
  );

  Future<void> resume(BuildContext context) => _confirmed(
    context,
    title: 'Reprendre ce mandat ?',
    message: 'Le mandat redevient actif aux mêmes conditions.',
    confirmLabel: 'Reprendre le mandat',
    action: mandate.resume,
    success: 'Mandat repris.',
  );

  Future<void> archive(BuildContext context) => _confirmed(
    context,
    title: 'Archiver ce mandat ?',
    message: 'Le mandat quitte la liste courante. Vous pourrez le restaurer depuis les archives.',
    confirmLabel: 'Archiver le mandat',
    action: mandate.archive,
    success: 'Mandat archivé.',
  );

  Future<void> restore(BuildContext context) => _confirmed(
    context,
    title: 'Restaurer ce mandat ?',
    message: 'Le mandat revient dans la liste courante.',
    confirmLabel: 'Restaurer le mandat',
    action: mandate.restore,
    success: 'Mandat restauré.',
  );

  Future<void> renew(BuildContext context, MandateDetail detail) async {
    final months = await showAppSheet<int>(
      context,
      builder: (_) => RenewSheet(suggestedMonths: detail.renewalMonths),
    );
    if (months == null || !context.mounted) return;
    await _confirmed(
      context,
      title: 'Renouveler ce mandat ?',
      message: 'Le mandat est prolongé de $months mois aux mêmes conditions.',
      confirmLabel: 'Renouveler le mandat',
      action: () => mandate.renew(months),
      success: 'Mandat renouvelé.',
    );
  }

  Future<void> terminate(BuildContext context) async {
    final command = await showAppSheet<TerminateCommand>(
      context,
      builder: (_) => const TerminateSheet(),
    );
    if (command == null || !context.mounted) return;
    final viewModel = preview(command.noticeGivenOn, command.effectiveOn);
    unawaited(viewModel.load());
    final confirmed = await showAppSheet<bool>(
      context,
      builder: (_) =>
          TerminationPreviewSheet(viewModel: viewModel, command: command),
    );
    viewModel.dispose();
    if (confirmed == true) {
      await _run(
        () => mandate.terminate(command),
        'Fin de mandat enregistrée.',
      );
    }
  }

  Future<void> amend(
    BuildContext context,
    MandateTerms current,
    String currency,
  ) async {
    await files.load();
    if (!context.mounted) return;
    final command = await showAppSheet<AmendCommand>(
      context,
      builder: (_) =>
          AmendSheet(current: current, currency: currency, files: files),
    );
    if (command == null || !context.mounted) return;
    await _confirmed(
      context,
      title: 'Enregistrer cet avenant ?',
      message:
          'Les nouveaux honoraires s’appliquent à compter du ${Formatters.dateLong(command.effectiveOn)}. L’avenant signé est conservé avec le mandat.',
      confirmLabel: 'Enregistrer l’avenant',
      action: () => mandate.amend(command),
      success: 'Avenant enregistré.',
    );
  }

  Future<void> addUnit(BuildContext context) async {
    final unit = await showOptionPicker<UnitOption>(
      context,
      title: 'Ajouter un bien au mandat',
      hint: 'Référence du lot ou nom du bien',
      viewModel: units,
      titleOf: (unit) => unit.label,
    );
    if (unit == null || !context.mounted) return;
    await _confirmed(
      context,
      title: 'Ajouter ce bien ?',
      message: '${unit.label} est couvert par ce mandat.',
      confirmLabel: 'Ajouter le bien',
      action: () => mandate.addUnit(UnitInput(unitId: unit.id)),
      success: 'Bien ajouté.',
    );
  }

  Future<void> removeUnit(BuildContext context, MandateUnitLine line) =>
      _confirmed(
        context,
        title: 'Retirer ce bien ?',
        message: '${line.label} n’est plus rattaché à ce brouillon.',
        confirmLabel: 'Retirer le bien',
        action: () => mandate.removeUnit(line.id),
        success: 'Bien retiré.',
        destructive: true,
      );

  Future<void> endUnit(
    BuildContext context,
    MandateUnitLine line,
    DateTime mandateEnd,
  ) async {
    final date = await showAppSheet<DateTime>(
      context,
      builder: (_) => EndUnitSheet(line: line, mandateEnd: mandateEnd),
    );
    if (date == null || !context.mounted) return;
    await _confirmed(
      context,
      title: 'Mettre fin à la couverture ?',
      message:
          '${line.label} cesse d’être couvert après le ${Formatters.dateLong(date)}.',
      confirmLabel: 'Confirmer la fin de couverture',
      action: () => mandate.endUnit(line.id, date),
      success: 'Fin de couverture enregistrée.',
      destructive: true,
    );
  }

  Future<void> dismissEndRequest(BuildContext context) async {
    final note = await showAppSheet<String>(
      context,
      builder: (_) => const DismissSheet(),
    );
    if (note == null || !context.mounted) return;
    await _confirmed(
      context,
      title: 'Écarter cette demande ?',
      message: 'Le propriétaire est informé que sa demande de fin de mandat n’est pas retenue.',
      confirmLabel: 'Écarter la demande',
      action: () => endRequest.dismiss(note),
      success: 'Demande écartée.',
    );
  }

  Future<void> share(BuildContext context) async {
    await files.load();
    if (!context.mounted) return;
    final command = await showAppSheet<ShareCommand>(
      context,
      builder: (_) => ShareSheet(files: files),
    );
    if (command == null || !context.mounted) return;
    await _confirmed(
      context,
      title: 'Partager cette pièce ?',
      message: 'Le mandant la verra dans son espace propriétaire.',
      confirmLabel: 'Partager la pièce',
      action: () => documents.share(command),
      success: 'Pièce partagée.',
    );
  }

  Future<void> unshare(BuildContext context, MandateDocument document) =>
      _confirmed(
        context,
        title: 'Retirer le partage ?',
        message: 'Le mandant ne verra plus cette pièce.',
        confirmLabel: 'Retirer le partage',
        action: () => documents.unshare(document.id),
        success: 'Partage retiré.',
        destructive: true,
      );

  Future<void> open(BuildContext context, String fileId, String title) =>
      showDocumentViewer(
        context,
        title: title,
        load: () => filesService.download(organization, fileId),
      );
}
