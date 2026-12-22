import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/documents/document_viewer.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../kit/kit_overlays.dart';
import '../display/mandate_labels.dart';
import '../models/mandate.dart';
import '../models/mandate_commands.dart';
import '../models/mandate_detail.dart';
import '../models/mandate_file_rows.dart';
import '../models/mandate_options.dart';
import '../services/mandate_files_service.dart';
import '../viewmodels/mandants_viewmodels.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import '../viewmodels/mandate_viewmodel.dart';
import 'activate_sheet.dart';
import 'end_sheet.dart';
import 'mandate_picker.dart';
import 'renew_sheet.dart';
import 'termination_preview_sheet.dart';
import 'terms_sheet.dart';
import 'unit_exit_dialog.dart';

typedef PreviewFactory = TerminationPreviewViewModel Function(
  DateTime noticeGivenOn,
  DateTime effectiveOn,
);

/// Gestes de la fiche. Les gestes sans saisie (suspendre, reprendre, classer,
/// partager) s'exécutent aussitôt et annoncent leur résultat par un message
/// bref ; ceux qui demandent une saisie la recueillent dans une feuille, qui
/// reste ouverte avec le refus du serveur tant que l'écriture n'a pas abouti.
class const MandateFlows({
  required final MandateViewModel mandate,
  required final MandateEndRequestViewModel endRequest,
  required final MandateDocumentsViewModel documents,
  required final MandateFilesViewModel files,
  required final MandateFilesService filesService,
  required final SearchOptionsViewModel<UnitOption> units,
  required final PreviewFactory preview,
  required final String organization,
  required final VoidCallback onWritten,
}) {
  Future<void> _announce(
    BuildContext context,
    Future<WriteResult> pending,
    String success,
  ) async {
    final result = await pending;
    if (!context.mounted) return;
    switch (result) {
      case WriteDone():
        onWritten();
        showKitToast(context, success);
      case WriteRefused(:final message):
        showKitToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> suspend(BuildContext context) async => _announce(
    context,
    mandate.suspend(),
    'Mandat suspendu : plus de reversement ni de nouvelle location',
  );

  Future<void> resume(BuildContext context) async =>
      _announce(context, mandate.resume(), 'Mandat repris');

  Future<void> dismissEndRequest(BuildContext context) async => _announce(
    context,
    endRequest.dismiss(null),
    'Demande classée sans suite',
  );

  Future<void> archive(BuildContext context) async {
    final confirmed = await showKitConfirm(
      context,
      title: 'Archiver ce mandat ?',
      message: 'Le mandat quitte la liste courante. Vous pourrez le restaurer depuis le filtre « Archivés ».',
      confirmLabel: 'Archiver le mandat',
    );
    if (!confirmed || !context.mounted) return;
    await _announce(context, mandate.archive(), 'Mandat archivé');
  }

  Future<void> restore(BuildContext context) async =>
      _announce(context, mandate.restore(), 'Mandat restauré');

  Future<void> activate(BuildContext context) async {
    unawaited(files.load());
    final done = await showKitSheet<bool>(
      context,
      builder: (_) => ActivateSheet(files: files, onSubmit: mandate.activate),
    );
    if (done == true && context.mounted) {
      onWritten();
      showKitToast(context, 'Mandat activé');
    }
  }

  Future<void> renew(BuildContext context, MandateDetail detail) async {
    final done = await showKitSheet<bool>(
      context,
      builder: (_) => RenewSheet(
        currentEnd: detail.summary.endDate,
        suggestedMonths: detail.renewalMonths,
        onSubmit: mandate.renew,
      ),
    );
    if (done == true && context.mounted) {
      onWritten();
      final end = mandate.state.dataOrNull?.summary.endDate;
      showKitToast(
        context,
        end == null
            ? 'Mandat renouvelé'
            : 'Mandat renouvelé jusqu’au ${MandateText.day(end)}',
      );
    }
  }

  Future<void> amend(BuildContext context, Mandate current) async {
    final terms = current.terms;
    if (terms == null) return;
    unawaited(files.load());
    final done = await showKitSheet<bool>(
      context,
      builder: (_) => TermsSheet(
        current: terms,
        currency: current.currency,
        files: files,
        onSubmit: mandate.amend,
      ),
    );
    if (done == true && context.mounted) {
      onWritten();
      showKitToast(context, 'Avenant enregistré, nouvelle version en vigueur');
    }
  }

  Future<void> terminate(BuildContext context, MandateDetail detail) async {
    final command = await showKitSheet<TerminateCommand>(
      context,
      builder: (_) => EndSheet(noticeMonths: detail.noticeMonths),
    );
    if (command == null || !context.mounted) return;
    final viewModel = preview(command.noticeGivenOn, command.effectiveOn);
    unawaited(viewModel.load());
    final confirmed = await showTerminationPreview(
      context,
      viewModel: viewModel,
    );
    viewModel.dispose();
    if (!confirmed || !context.mounted) return;
    final end = MandateText.day(command.effectiveOn);
    await _announce(
      context,
      mandate.terminate(command),
      'Mandat terminé, fin au $end',
    );
  }

  Future<void> addUnit(BuildContext context) async {
    final unit = await showMandatePicker<UnitOption>(
      context,
      title: 'Ajouter un logement',
      hint: 'Référence du lot ou nom du bien',
      viewModel: units,
      titleOf: (unit) => unit.label,
    );
    if (unit == null || !context.mounted) return;
    await _announce(
      context,
      mandate.addUnit(UnitInput(unitId: unit.id)),
      'Logement ajouté au mandat',
    );
  }

  Future<void> exitUnit(BuildContext context, MandateUnitLine line) async {
    final confirmed = await showUnitExitDialog(
      context,
      name: line.propertyName ?? line.label,
    );
    if (!confirmed || !context.mounted) return;
    await _announce(
      context,
      mandate.endUnit(line.id, mandateToday()),
      'Logement sorti du mandat',
    );
  }

  Future<void> removeUnit(BuildContext context, MandateUnitLine line) async {
    final confirmed = await showKitConfirm(
      context,
      title: 'Retirer ce logement ?',
      message: '${line.label} n’est plus rattaché à ce brouillon.',
      confirmLabel: 'Retirer le logement',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    await _announce(
      context,
      mandate.removeUnit(line.id),
      'Logement retiré du brouillon',
    );
  }

  Future<void> toggleShare(BuildContext context, MandateFileRow row) async {
    if (row.shared) {
      final shareId = row.shareId;
      if (shareId == null) {
        showKitToast(
          context,
          'Ce partage n’est pas à jour : actualisez la fiche.',
          warning: true,
        );
        return;
      }
      await _announce(
        context,
        documents.unshare(shareId),
        'Document retiré de l’espace propriétaire',
      );
      return;
    }
    await _announce(
      context,
      documents.share(
        ShareCommand(storedFileId: row.fileId, kind: row.shareKind),
      ),
      'Document partagé avec le propriétaire',
    );
  }

  Future<void> addDocument(BuildContext context) async {
    final name = await files.pickAndFile();
    if (!context.mounted) return;
    if (name != null) {
      onWritten();
      showKitToast(context, 'Document ajouté, non partagé par défaut');
    } else if (files.uploadError case final message?) {
      showKitToast(context, message, warning: true);
    }
  }

  Future<void> open(BuildContext context, String fileId, String title) =>
      showDocumentViewer(
        context,
        title: title,
        load: () => filesService.download(organization, fileId),
      );
}
