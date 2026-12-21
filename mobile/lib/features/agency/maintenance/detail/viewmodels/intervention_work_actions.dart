import 'dart:typed_data';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../models/intervention_parts.dart';
import '../../../viewmodels/agency_intervention_viewmodel.dart';
import '../models/detail_commands.dart';
import '../services/intervention_work_service.dart';

/// Écritures de visites, devis, factures et pièces : elles passent toutes par
/// le verrou d'écriture de la fiche, qui est relue après chaque succès (le
/// statut et la `lock_version` de l'intervention changent côté serveur).
class const InterventionWorkActions(
  final AgencyInterventionViewModel viewModel,
  final InterventionWorkService service,
) {
  String get _org => viewModel.organization;

  String get _id => viewModel.id;

  Future<WriteResult> createVisit(VisitCommand command) => viewModel.act(
    'visit-new|${command.fingerprint}',
    (_, _) => service.createVisit(_org, _id, command),
  );

  Future<WriteResult> counterVisit(String visitId, VisitCommand command) =>
      viewModel.act(
        'visit-patch|$visitId|${command.fingerprint}',
        (_, _) => service.updateVisit(_org, _id, visitId, command),
      );

  Future<WriteResult> confirmVisit(String visitId) => viewModel.act(
    'visit-confirm|$visitId',
    (_, _) => service.confirmVisit(_org, _id, visitId),
  );

  Future<WriteResult> completeVisit(String visitId) => viewModel.act(
    'visit-done|$visitId',
    (_, _) => service.completeVisit(_org, _id, visitId),
  );

  Future<WriteResult> cancelVisit(String visitId) => viewModel.act(
    'visit-cancel|$visitId',
    (_, _) => service.cancelVisit(_org, _id, visitId),
  );

  Future<WriteResult> markNoShow(String visitId) => viewModel.act(
    'visit-no-show|$visitId',
    (_, _) => service.markNoShow(_org, _id, visitId),
  );

  Future<WriteResult> submitQuote(String quoteId) => viewModel.act(
    'quote-submit|$quoteId',
    (_, _) => service.submitQuote(_org, _id, quoteId),
  );

  Future<WriteResult> refuseQuote(String quoteId) => viewModel.act(
    'quote-refuse|$quoteId',
    (_, _) => service.refuseQuote(_org, _id, quoteId),
  );

  Future<WriteResult> cancelInvoice(String invoiceId) => viewModel.act(
    'invoice-cancel|$invoiceId',
    (_, _) => service.cancelInvoice(_org, _id, invoiceId),
  );

  Future<WriteResult> allocate(String invoiceId, AllocationCommand command) =>
      viewModel.act(
        'allocate|$invoiceId|${command.fingerprint}',
        (_, key) => service.allocate(
          _org,
          _id,
          invoiceId,
          command,
          idempotencyKey: key,
        ),
      );

  Future<WriteResult> cancelAllocation(String allocationId) => viewModel.act(
    'allocation-cancel|$allocationId',
    (_, _) => service.cancelAllocation(_org, allocationId),
  );

  Future<WriteResult> pay(String invoiceId, PaymentCommand command) =>
      viewModel.act(
        'pay|$invoiceId|${command.fingerprint}',
        (_, key) =>
            service.pay(_org, _id, invoiceId, command, idempotencyKey: key),
      );

  Future<WriteResult> cancelPayment(String paymentId) => viewModel.act(
    'payment-cancel|$paymentId',
    (_, _) => service.cancelPayment(_org, paymentId),
  );

  /// Dépôt d'une pièce (pas d'idempotence côté serveur) : renvoie la pièce
  /// créée, ou le message du refus. La fiche est relue après un succès.
  Future<({InterventionFile? file, String? error})> upload({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required UploadKind kind,
  }) async {
    InterventionFile? uploaded;
    final result = await viewModel.act(
      'upload|${kind.key}|$fileName|${bytes.length}|${DateTime.now().microsecondsSinceEpoch}',
      (_, _) async {
        uploaded = await service.upload(
          _org,
          _id,
          bytes: bytes,
          fileName: fileName,
          mimeType: mimeType,
          kind: kind,
        );
      },
    );
    return (
      file: uploaded,
      error: result is WriteRefused ? result.message : null,
    );
  }

  Future<WriteResult> shareFile(String fileId, {required bool toOwner}) =>
      viewModel.act(
        'share|$fileId|$toOwner',
        (_, _) => service.shareFile(_org, _id, fileId, visibleToOwner: toOwner),
      );
}
