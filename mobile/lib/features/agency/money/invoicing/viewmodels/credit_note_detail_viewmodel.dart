import '../../../../../core/models/money.dart';
import '../../../../../core/services/api_client.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/catalog_models.dart';
import '../models/invoice_detail.dart';
import '../services/invoicing_lookup_service.dart';
import '../services/invoicing_service.dart';
import 'invoicing_errors.dart';

/// Un avoir avec ce qui l'entoure : facture d'origine (règlements compris),
/// tous les avoirs émis sur elle et le destinataire.
class const CreditNoteFile({
  required final InvoiceDetail note,
  required final InvoiceDetail origin,
  required final List<InvoiceDetail> siblings,
  final PartyContact? recipient,
}) {
  bool get isFull => note.totalGross == origin.totalGross;

  Money get credited => Money(
    siblings.fold(0, (sum, entry) => sum + entry.totalGross.minor),
    origin.currency,
  );
}

class CreditNoteDetailViewModel(
  final InvoicingService _service,
  final InvoicingLookupService _lookup,
  final String organization,
  final String creditNoteId, {
  super.logger,
}) extends AsyncViewModel<CreditNoteFile>
    with IdempotentWrites<CreditNoteFile> {
  @override
  Future<CreditNoteFile> fetch() async {
    final note = await _service.invoice(organization, creditNoteId);
    final originId =
        note.creditedInvoiceId ??
        (throw const FormatException('Avoir sans facture d’origine'));
    final origin = await _service.invoice(organization, originId);
    return CreditNoteFile(
      note: note,
      origin: origin,
      siblings: await _service.creditNotesOf(organization, origin),
      recipient: await _recipient(note.recipientPartyId),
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

  Future<WriteResult> send() async {
    final result = await write(
      'send',
      (key) => _service.send(organization, creditNoteId, idempotencyKey: key),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<DownloadedFile> pdf() => _service.pdf(organization, creditNoteId);
}
