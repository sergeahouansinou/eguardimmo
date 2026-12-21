import '../../../../../core/services/api_client.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/catalog_models.dart';
import '../models/invoice_detail.dart';
import '../models/payment_credit_input.dart';
import '../services/invoicing_lookup_service.dart';
import '../services/invoicing_service.dart';
import 'invoicing_errors.dart';

/// Une pièce avec ce qui l'entoure : destinataire, avoirs émis sur elle (si
/// c'est une facture) ou facture d'origine (si c'est un avoir).
class const InvoiceFile({
  required final InvoiceDetail invoice,
  required final List<InvoiceDetail> creditNotes,
  final PartyContact? recipient,
  final InvoiceDetail? origin,
}) {}

class InvoiceDetailViewModel(
  final InvoicingService _service,
  final InvoicingLookupService _lookup,
  final String organization,
  final String invoiceId, {
  super.logger,
}) extends AsyncViewModel<InvoiceFile> with IdempotentWrites<InvoiceFile> {
  @override
  Future<InvoiceFile> fetch() async {
    final invoice = await _service.invoice(organization, invoiceId);
    final originId = invoice.creditedInvoiceId;
    final creditNotes = invoice.isCreditNote || invoice.isDraft
        ? const <InvoiceDetail>[]
        : await _service.creditNotesOf(organization, invoice);
    return InvoiceFile(
      invoice: invoice,
      creditNotes: creditNotes,
      origin: originId == null
          ? null
          : await _service.invoice(organization, originId),
      recipient: await _recipient(invoice.recipientPartyId),
    );
  }

  Future<PartyContact?> _recipient(String id) async {
    try {
      return await _lookup.party(organization, id);
    } on ApiException catch (error) {
      if (error.isNotFound || error.isForbidden) return null;
      rethrow;
    }
  }

  @override
  String messageFor(ApiException error) => InvoicingErrors.message(error);

  Future<WriteResult> issue() => _act(
    'issue',
    (key) => _service.issue(organization, invoiceId, idempotencyKey: key),
  );

  Future<WriteResult> discard() => write(
    'discard',
    (key) => _service.discard(organization, invoiceId, idempotencyKey: key),
  );

  Future<WriteResult> send() => _act(
    'send',
    (key) => _service.send(organization, invoiceId, idempotencyKey: key),
  );

  Future<WriteResult> recordPayment(PaymentInput input) => _act(
    'payment|${input.fingerprint}',
    (key) => _service.recordPayment(
      organization,
      invoiceId,
      input,
      idempotencyKey: key,
    ),
  );

  Future<WriteResult> cancelPayment(String paymentId) => _act(
    'cancel|$paymentId',
    (key) =>
        _service.cancelPayment(organization, paymentId, idempotencyKey: key),
  );

  Future<DownloadedFile> pdf() => _service.pdf(organization, invoiceId);

  Future<WriteResult> _act(
    String fingerprint,
    Future<void> Function(String key) send,
  ) async {
    final result = await write(fingerprint, send);
    if (result is WriteDone) await load();
    return result;
  }
}
