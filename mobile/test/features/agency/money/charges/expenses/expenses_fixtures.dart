import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../../../helpers/agency_api.dart';
import '../../../../../helpers/api_fixtures.dart';
import '../../../../../helpers/fakes.dart';
import '../regularization/regularization_fixtures.dart';

const categoryId = '01a1ef81-7700-7000-8000-000000000001';
const statementCategoryId = '01a1ef81-7700-7000-8000-000000000002';
const newExpenseId = '01a1ef81-7500-7000-8000-000000000009';
const cancelledExpenseId = '01a1ef81-7500-7000-8000-000000000002';
const supplierInvoiceId = '01a1ef81-7500-7000-8000-000000000003';
const secondFileId = '01a1ef81-7600-7000-8000-000000000002';

String get expensesPath => '$chargesPath/expenses';

Map<String, Object?> expenseRecord({
  String id = expenseId,
  String status = 'recorded',
  String settlement = 'bank',
  bool posted = true,
  List<String> files = const [fileId],
  String? cancelReason,
  int total = 150000,
  int recoverable = 120000,
  int tax = 25000,
}) => {
  'id': id,
  'property_id': propertyId,
  'unit_id': null,
  'kind': 'payment',
  'category_term_id': categoryId,
  'payee_party_id': null,
  'payee_label': 'Veolia Eau',
  'reference': 'F-2025-118',
  'document_on': '2025-06-15',
  'service_from': '2025-06-01',
  'service_to': '2025-07-01',
  'total_gross': money(total),
  'tax_amount': money(tax),
  'recoverable_amount': money(recoverable),
  'recoverable_rubric': recoverable > 0 ? 'water' : null,
  'settlement': settlement,
  'paid_on': '2025-06-20',
  'mandate_id': null,
  'mandant_party_id': null,
  'status': status,
  'cancel_reason': cancelReason,
  'posted': posted,
  'files': files,
  'lock_version': 1,
  'created_at': '2025-06-16T09:00:00+00:00',
};

Map<String, Object?> categoryTerm(
  String id,
  String key,
  String label,
  String semanticKey,
) => {
  'id': id,
  'vocabulary': 'expense_category',
  'key': key,
  'labels': {'fr': label},
  'semantic_key': semanticKey,
  'parent_id': null,
  'position': 0,
  'metadata': {'recoverable_by_default': true},
  'platform': true,
  'system': true,
  'archived': false,
  'hidden': false,
  'overridden': false,
};

Map<String, Object?> expenseRowJson({
  String source = 'expense',
  String id = expenseId,
  String state = 'paid',
  int amount = 150000,
  String? supplier = 'Veolia Eau',
  int recoverable = 120000,
}) {
  final isInvoice = source == 'supplier_invoice';
  return {
    'source': source,
    'id': id,
    'intervention': isInvoice
        ? {
            'id': '01a1ef81-7b00-7000-8000-000000000001',
            'title': 'Fuite chaufferie',
          }
        : null,
    'date': '2025-06-15',
    'due_on': isInvoice ? '2025-07-15' : null,
    'reference': 'F-2025-118',
    'supplier': {'id': null, 'name': supplier},
    'property': {'id': propertyId, 'name': 'Résidence Roy'},
    'unit': null,
    'mandant': null,
    'category': {'id': categoryId, 'label': 'Eau'},
    'amount': money(amount),
    'outstanding': isInvoice ? money(amount) : null,
    'recoverable': isInvoice
        ? null
        : {
            'state': recoverable == 0 ? 'none' : 'partial',
            'amount': money(recoverable),
            'rubric': recoverable == 0 ? null : 'water',
          },
    'state': state,
    'settlement': isInvoice ? null : 'bank',
    'lock_version': 1,
  };
}

Map<String, Object?> expenseOverviewJson({
  List<Map<String, Object?>>? rows,
  int page = 1,
  int lastPage = 1,
  int total = 2,
}) => {
  'data':
      rows ??
      [
        expenseRowJson(),
        expenseRowJson(
          source: 'supplier_invoice',
          id: supplierInvoiceId,
          state: 'to_pay',
          amount: 48000,
          supplier: 'Plomberie Martin',
        ),
      ],
  'links': {'first': null, 'last': null, 'prev': null, 'next': null},
  'meta': {
    'page': page,
    'per_page': 100,
    'total': total,
    'last_page': lastPage,
    'as_of': '2026-12-21',
    'tabs': {'all': 2, 'to_approve': 0, 'to_pay': 1, 'paid': 1},
    'kpis': {
      'spent': {'month': '2026-12', 'amount': money(150000), 'count': 1},
      'to_pay': {'amount': money(48000), 'count': 1},
      'to_approve': {'amount': money(0), 'count': 0},
      'recoverable': {'month': '2026-12', 'amount': money(120000)},
    },
    'totals': {'amount': money(198000)},
    'choices': {
      'categories': [
        {'id': categoryId, 'label': 'Eau'},
      ],
      'properties': [
        {'id': propertyId, 'label': 'Résidence Roy'},
      ],
      'mandants': <Map<String, Object?>>[],
      'suppliers': <Map<String, Object?>>[],
    },
  },
};

/// Serveur de dépenses : les routes de dépenses d'abord, le reste (choix
/// communs, régularisation) par [ChargesApi]. `script` impose la réponse
/// suivante d'une route (`METHODE /chemin`, relatif à l'organisation).
class ExpensesApi() {
  final base = ChargesApi();
  Object? expense = expenseRecord();
  Object? overview = expenseOverviewJson();
  Object? register = pageOf([
    expenseRecord(),
    expenseRecord(
      id: cancelledExpenseId,
      status: 'cancelled',
      cancelReason: 'Doublon',
      posted: false,
    ),
  ]);
  Object? created = expenseRecord(id: newExpenseId);
  Object? categories = {
    'data': [
      categoryTerm(categoryId, 'water_supply', 'Eau', 'expense.water'),
      categoryTerm(
        statementCategoryId,
        'co_ownership',
        'Charges de copropriété',
        'expense.co_ownership',
      ),
    ],
  };
  final List<RecordedCall> uploads = [];
  bool readOnly = false;

  Map<String, List<Object?>> get script => base.script;

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (call.path.startsWith(prefix)) {
      final rest = call.path.substring(prefix.length);
      final queued = script['${call.method} $rest'];
      if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
      final own = _own(call, rest);
      if (own != null) return own;
    }
    return base.call(call);
  }

  Object? _own(RecordedCall call, String rest) {
    const one = '/charges/expenses/$expenseId';
    return switch ((call.method, rest)) {
      ('GET', '/roles') when readOnly => _readOnlyRoles(),
      ('GET', '/catalog/vocabularies/expense_category/terms') => categories,
      ('GET', '/charges/expenses/overview') => overview,
      ('GET', '/charges/expenses') => register,
      ('GET', _) when rest == one => {'data': expense},
      ('GET', '/charges/expenses/$cancelledExpenseId') => {
        'data': expenseRecord(
          id: cancelledExpenseId,
          status: 'cancelled',
          cancelReason: 'Doublon',
          posted: false,
        ),
      },
      ('DOWNLOAD', _) when rest.startsWith('/charges/expenses.csv') =>
        Uint8List.fromList(
          'date;bien;total_minor\n2025-06-15;Résidence Roy;150000'.codeUnits,
        ),
      ('DOWNLOAD', _) when rest.startsWith('$one/files/') => Uint8List.fromList(
        '%PDF-1.4 justificatif'.codeUnits,
      ),
      ('POST', '/charges/expenses') => {'data': created},
      ('POST', _) when rest == '$one/approve' => _change(status: 'recorded'),
      ('POST', _) when rest == '$one/cancel' => _change(status: 'cancelled'),
      ('POST', _) when rest == '$one/files' => {
        'data': {
          'id': secondFileId,
          'expense_id': expenseId,
          'stored_file_id': secondFileId,
        },
      },
      _ => null,
    };
  }

  Object? _readOnlyRoles() {
    final roles = apiObject('agency/roles_manager');
    final data = roles['data']! as Map<String, Object?>;
    for (final domain in data['domains']! as List<Object?>) {
      final entry = domain! as Map<String, Object?>;
      if (entry['key'] == 'charges') {
        (entry['levels']! as Map<String, Object?>)['manager'] = 'read';
      }
    }
    return roles;
  }

  Object? _change({required String status}) {
    expense = expenseRecord(status: status);
    return {'data': expense};
  }
}

ApiException twoFactorRequired() => refusal(
  403,
  'charges_two_factor_required',
  'La double authentification est requise.',
);
