import 'dart:typed_data';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';

const invoiceId = '01a24d30-0000-7000-8000-000000000001';
const draftId = '01a24d30-0000-7000-8000-000000000002';
const creditNoteId = '01a24d30-0000-7000-8000-000000000003';
const lineId = '01a24d31-0000-7000-8000-000000000001';
const lineTwoId = '01a24d31-0000-7000-8000-000000000002';
const paymentId = '01a24d32-0000-7000-8000-000000000001';
const partyId = '01a24d33-0000-7000-8000-000000000001';
const termId = '01a24d34-0000-7000-8000-000000000001';
const rateId = '01a24d35-0000-7000-8000-000000000001';

String get base => '/org/$agencyOrgId';

Map<String, Object?> money(int amount) => {'amount': amount, 'currency': 'EUR'};

Map<String, Object?> rowJson({
  String id = invoiceId,
  String kind = 'invoice',
  String? number = 'F-2026-0001',
  String status = 'issued',
  String state = 'sent',
  int gross = 24000,
  int net = 20000,
  int? outstanding = 24000,
  String? sentAt,
  String recipient = 'Camille Hernandez',
  String issuedOn = '2026-12-01',
}) => {
  'id': id,
  'kind': kind,
  'number': number,
  'recipient': {'id': partyId, 'name': recipient, 'is_mandant': false},
  'subject': 'Honoraires de gestion — décembre',
  'issued_on': status == 'draft' ? null : issuedOn,
  'due_on': '2026-12-31',
  'total_net': money(net),
  'total_gross': money(gross),
  'outstanding': outstanding == null ? null : money(outstanding),
  'status': status,
  'state': state,
  'sent_at': sentAt,
  'lock_version': 1,
};

Map<String, Object?> overviewJson(
  List<Object?> rows, {
  int lastPage = 1,
  int page = 1,
}) => {
  'data': rows,
  'meta': {
    'page': page,
    'per_page': 100,
    'total': rows.length,
    'last_page': lastPage,
    'as_of': '2026-12-21',
    'tabs': {'all': 3, 'draft': 1, 'sent': 1, 'overdue': 1, 'paid': 0},
    'kpis': {
      'invoiced': {'month': '2026-12', 'amount': money(24000), 'count': 1},
      'receivable': {'amount': money(48000), 'count': 2},
      'overdue': {'amount': money(24000), 'count': 1},
      'drafts': {'amount': money(12000), 'count': 1},
    },
    'totals': {'total_net': money(20000), 'total_gross': money(24000)},
    'choices': {
      'recipients': [
        {'value': partyId, 'label': 'Camille Hernandez'},
      ],
    },
  },
};

Map<String, Object?> lineJson({
  String id = lineId,
  String description = 'Honoraires de gestion — décembre',
  int quantity = 1000,
  int unitPrice = 20000,
  int net = 20000,
  String? credited,
}) => {
  'id': id,
  'position': 1,
  'item_term_id': termId,
  'description': description,
  'quantity_milli': quantity,
  'unit_price': unitPrice,
  'net_amount': net,
  'tax_category': 'S',
  'tax_rate_pcm': 20000,
  'credited_line_id': credited,
};

Map<String, Object?> paymentJson({String? cancelledAt}) => {
  'id': paymentId,
  'invoice_id': invoiceId,
  'amount': money(10000),
  'method': 'transfer',
  'paid_on': '2026-12-10',
  'reference': 'VIR-1204',
  'cancelled_at': cancelledAt,
  'recorded_at': '2026-12-10T09:30:00+00:00',
  'replayed': null,
};

Map<String, Object?> invoiceJson({
  String id = invoiceId,
  String kind = 'invoice',
  String status = 'issued',
  String? number = 'F-2026-0001',
  int lockVersion = 1,
  int? outstanding = 14000,
  String? sentAt,
  String? creditedInvoiceId,
  String? creditReason,
  String? overdueFlaggedAt,
  List<Object?>? lines,
  List<Object?>? payments,
}) => {
  'id': id,
  'kind': kind,
  'status': status,
  'number': number,
  'credited_invoice_id': creditedInvoiceId,
  'issued_on': status == 'draft' ? null : '2026-12-01',
  'due_on': '2026-12-31',
  'service_from': '2026-12-01',
  'service_to': '2026-12-31',
  'recipient_party_id': partyId,
  'lease_id': null,
  'mandate_id': null,
  'currency': 'EUR',
  'total_net': money(20000),
  'total_tax': money(4000),
  'total_gross': money(24000),
  'outstanding': outstanding == null ? null : money(outstanding),
  'credit_reason': creditReason,
  'lock_version': lockVersion,
  'overdue_flagged_at': overdueFlaggedAt,
  'sent_at': sentAt,
  'created_at': '2026-11-28T08:00:00+00:00',
  'lines': lines ?? [lineJson()],
  'taxes': [
    {
      'tax_code': 'vat',
      'category': 'S',
      'rate_pcm': 20000,
      'base_amount': 20000,
      'tax_amount': 4000,
    },
  ],
  'payments': payments ?? [paymentJson()],
  'replayed': null,
};

Map<String, Object?> rolesJson({
  String invoices = 'write',
  String credit = 'write',
}) => {
  'data': {
    'current_role': 'owner',
    'domains': [
      {
        'key': 'invoices',
        'levels': {'owner': invoices},
        'two_factor': false,
      },
      {
        'key': 'credit_notes',
        'levels': {'owner': credit},
        'two_factor': false,
      },
    ],
  },
};

Map<String, Object?> termJson(
  String id,
  String key,
  String label, {
  Map<String, Object?> metadata = const {},
}) => {
  'id': id,
  'key': key,
  'labels': {'fr': label, 'en': label},
  'semantic_key': null,
  'metadata': metadata,
  'archived': false,
  'hidden': false,
};

Map<String, Object?> itemTermsJson() => {
  'data': [termJson(termId, 'management_fee', 'Honoraires de gestion')],
};

Map<String, Object?> taxRatesJson() => {
  'data': [
    termJson(
      rateId,
      'fr_vat_normal',
      'TVA 20 %',
      metadata: {
        'country': 'FR',
        'category': 'S',
        'rate_pcm': 20000,
        'tax_code': 'vat',
        'effective_from': '2014-01-01',
      },
    ),
    termJson(
      '01a24d35-0000-7000-8000-000000000002',
      'fr_vat_reduced',
      'TVA 5,5 %',
      metadata: {
        'country': 'FR',
        'category': 'S',
        'rate_pcm': 5500,
        'tax_code': 'vat',
        'effective_from': '2014-01-01',
      },
    ),
  ],
};

Map<String, Object?> partyListJson() => {
  'data': [
    {
      'id': partyId,
      'kind': 'person',
      'display_name': 'Camille Hernandez',
      'primary_email': 'camille@example.test',
      'primary_phone': null,
      'is_anonymized': false,
      'archived_at': null,
    },
  ],
  'meta': {'next_cursor': null, 'per_page': 20},
};

Map<String, Object?> partyShowJson({
  bool withEmail = true,
  String kind = 'person',
}) => {
  'data': {
    'id': partyId,
    'kind': kind,
    'display_name': 'Camille Hernandez',
    'contact_points': [
      if (withEmail)
        {'type': 'email', 'value': 'camille@example.test', 'is_primary': true},
    ],
  },
};

Map<String, Object?> cursorPage(List<Object?> data) => {
  'data': data,
  'meta': {'next_cursor': null, 'per_page': 100},
};

final pdfBytes = Uint8List.fromList('%PDF-1.4 test'.codeUnits);

/// Faux serveur de facturation : lectures par chemin, écritures déléguées.
class InvoicingApi({final Object? Function(RecordedCall call)? onWrite}) {
  Map<String, Object?> invoice = invoiceJson();
  List<Object?> rows = [rowJson()];
  List<Object?> creditNotes = const [];
  List<Object?> creditRows = const [];
  Map<String, Object?> roles = rolesJson();
  Map<String, Object?> parties = partyListJson();
  Map<String, Object?> itemTerms = itemTermsJson();
  Map<String, Object?> taxRates = taxRatesJson();
  Map<String, Object?> party = partyShowJson();
  Map<String, Map<String, Object?>> others = {};
  Map<String, Object?> Function()? overview;
  Object? Function(RecordedCall call)? before;

  Object? call(RecordedCall call) {
    final early = before?.call(call);
    if (early != null) return early;
    if (call.method == 'DOWNLOAD') return pdfBytes;
    if (call.method != 'GET') return onWrite?.call(call);
    if (!call.path.startsWith(base)) return null;
    final path = call.path.substring(base.length);
    if (path == '/invoices/overview') {
      if (call.query?['state'] == 'credit_note') {
        return overviewJson(creditRows);
      }
      return overview?.call() ?? overviewJson(rows);
    }
    if (path == '/invoices') return cursorPage(creditNotes);
    if (path == '/roles') return roles;
    if (path == '/catalog/vocabularies/invoice_item/terms') {
      return itemTerms;
    }
    if (path == '/catalog/vocabularies/tax_rate/terms') return taxRates;
    if (path == '/parties') return parties;
    if (path == '/parties/$partyId') return party;
    if (path == '/invoices/${invoice['id']}') return {'data': invoice};
    final other = others[path.replaceFirst('/invoices/', '')];
    if (other != null) return {'data': other};
    return null;
  }
}
