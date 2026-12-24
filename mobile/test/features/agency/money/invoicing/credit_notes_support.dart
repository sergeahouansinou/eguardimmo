import '../../../../helpers/fakes.dart';
import 'invoicing_fixtures.dart';

Map<String, Object?> creditNoteJson({String? sentAt}) => invoiceJson(
  id: creditNoteId,
  kind: 'credit_note',
  number: 'AV-2026-0001',
  creditedInvoiceId: invoiceId,
  creditReason: 'Remise commerciale',
  lines: [lineJson(credited: lineId)],
  payments: [],
  sentAt: sentAt,
);

InvoicingApi creditNotesApi({
  Object? Function(RecordedCall call)? onWrite,
  String? sentAt,
  int gross = 24000,
}) => InvoicingApi(onWrite: onWrite)
  ..creditRows = [
    rowJson(
      id: creditNoteId,
      kind: 'credit_note',
      number: 'AV-2026-0001',
      state: 'credit_note',
      gross: gross,
      outstanding: null,
      sentAt: sentAt,
    ),
  ]
  ..creditNotes = [
    {
      ...rowJson(id: creditNoteId, kind: 'credit_note'),
      'credited_invoice_id': invoiceId,
      'credit_reason': 'Remise commerciale',
    },
  ]
  ..others = {creditNoteId: creditNoteJson(sentAt: sentAt)};
