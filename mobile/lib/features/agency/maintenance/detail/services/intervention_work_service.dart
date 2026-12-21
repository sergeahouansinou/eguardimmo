import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/image_header.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../../../models/intervention_parts.dart';
import '../models/detail_commands.dart';
import '../models/tax_rate.dart';

/// Visites, devis, factures et fichiers d'une intervention. Les réponses des
/// écritures ne portent pas l'état de l'intervention : l'appelant relit la
/// fiche. Aucune clé d'en-tête : seules les factures, imputations et
/// règlements portent leur `idempotency_key` dans le corps.
class const InterventionWorkService(final ApiClient _api) {
  Future<List<TaxRateOption>> taxRates(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_org(organization)}/catalog/vocabularies/tax_rate/terms',
      ),
      'taux de TVA',
    ))
      TaxRateOption.fromJson(Json.object(entry, 'taux de TVA')),
  ];

  /// Pièce actuelle d'un devis : la modification du devis la cite à nouveau.
  Future<String> quoteFileId(String organization, String quoteId) async {
    final data = Json.data(
      await _api.get(
        '${_org(organization)}/quotes/${PathIds.uuid(quoteId)}/submission',
      ),
      'devis',
    );
    return Json.string(Json.child(data, 'quote'), 'file_id');
  }

  Future<void> createVisit(String organization, String id, VisitCommand c) =>
      _send('POST', '${_base(organization, id)}/visits', c.toJson());

  Future<void> updateVisit(
    String organization,
    String id,
    String visitId,
    VisitCommand command,
  ) => _send('PATCH', _visit(organization, id, visitId), command.toJson());

  Future<void> confirmVisit(String organization, String id, String visitId) =>
      _send('POST', '${_visit(organization, id, visitId)}/confirm');

  Future<void> completeVisit(String organization, String id, String visitId) =>
      _send('POST', '${_visit(organization, id, visitId)}/done');

  Future<void> cancelVisit(String organization, String id, String visitId) =>
      _send('POST', '${_visit(organization, id, visitId)}/cancel');

  Future<void> markNoShow(String organization, String id, String visitId) =>
      _send('POST', '${_visit(organization, id, visitId)}/no-show');

  Future<void> createQuote(String organization, String id, QuoteDraft draft) =>
      _send('POST', '${_base(organization, id)}/quotes', draft.toJson());

  Future<void> updateQuote(
    String organization,
    String id,
    String quoteId,
    QuoteDraft draft,
  ) => _send('PATCH', _quote(organization, id, quoteId), draft.toJson());

  Future<void> submitQuote(String organization, String id, String quoteId) =>
      _send('POST', '${_quote(organization, id, quoteId)}/submit');

  Future<void> refuseQuote(String organization, String id, String quoteId) =>
      _send('POST', '${_quote(organization, id, quoteId)}/refuse');

  Future<void> createInvoice(
    String organization,
    String id,
    InvoiceDraft draft, {
    required String idempotencyKey,
  }) => _send(
    'POST',
    '${_base(organization, id)}/invoices',
    draft.toJson(idempotencyKey),
  );

  Future<void> cancelInvoice(
    String organization,
    String id,
    String invoiceId,
  ) => _send('POST', '${_invoice(organization, id, invoiceId)}/cancel');

  Future<void> allocate(
    String organization,
    String id,
    String invoiceId,
    AllocationCommand command, {
    required String idempotencyKey,
  }) => _send(
    'POST',
    '${_invoice(organization, id, invoiceId)}/allocations',
    command.toJson(idempotencyKey),
  );

  Future<void> cancelAllocation(
    String organization,
    String allocationId,
  ) => _send(
    'POST',
    '${_org(organization)}/allocations/${PathIds.uuid(allocationId)}/cancel',
  );

  Future<void> pay(
    String organization,
    String id,
    String invoiceId,
    PaymentCommand command, {
    required String idempotencyKey,
  }) => _send(
    'POST',
    '${_invoice(organization, id, invoiceId)}/payments',
    command.toJson(idempotencyKey),
  );

  Future<void> cancelPayment(String organization, String paymentId) => _send(
    'POST',
    '${_org(organization)}/supplier-payments/${PathIds.uuid(paymentId)}/cancel',
  );

  /// Dépôt d'une pièce : pas d'idempotence côté serveur, un renvoi crée un
  /// doublon. L'appelant garde l'identifiant obtenu tant qu'il sert.
  Future<InterventionFile> upload(
    String organization,
    String id, {
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required UploadKind kind,
    bool visibleToOwner = false,
  }) async => InterventionFile.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization, id)}/files',
        body: FormData.fromMap({
          'kind': kind.key,
          'visible_to_owner': visibleToOwner ? '1' : '0',
          'file': MultipartFile.fromBytes(
            bytes,
            filename: fileName,
            contentType: DioMediaType.parse(mimeType),
          ),
        }),
      ),
      'pièce',
    ),
  );

  Future<InterventionFile> shareFile(
    String organization,
    String id,
    String fileId, {
    required bool visibleToOwner,
  }) async => InterventionFile.fromJson(
    Json.data(
      await _api.patch(
        '${_base(organization, id)}/files/${PathIds.uuid(fileId)}',
        body: {'visible_to_owner': visibleToOwner},
      ),
      'pièce',
    ),
  );

  static String mimeOf(Uint8List bytes) =>
      ImageHeaders.parse(bytes)?.format.mimeType ?? 'application/pdf';

  Future<void> _send(String method, String path, [Object? body]) async {
    if (method == 'PATCH') {
      await _api.patch(path, body: body);
    } else {
      await _api.post(path, body: body);
    }
  }

  String _org(String organization) => '/org/${PathIds.segment(organization)}';

  String _base(String organization, String id) =>
      '${_org(organization)}/interventions/${PathIds.uuid(id)}';

  String _visit(String organization, String id, String visitId) =>
      '${_base(organization, id)}/visits/${PathIds.uuid(visitId)}';

  String _quote(String organization, String id, String quoteId) =>
      '${_base(organization, id)}/quotes/${PathIds.uuid(quoteId)}';

  String _invoice(String organization, String id, String invoiceId) =>
      '${_base(organization, id)}/invoices/${PathIds.uuid(invoiceId)}';
}
