import 'dart:async';

import 'package:eguardimmo/core/reauth/reauth_guard.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_choices.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_enums.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense_filter.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense_input.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/services/expenses_service.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/viewmodels/expense_register_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/viewmodels/expense_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/viewmodels/new_expense_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/agency_api.dart';
import '../../../../../helpers/fakes.dart';
import '../regularization/regularization_fixtures.dart';
import 'expenses_fixtures.dart';

Future<List<UnitChoice>> _units(String propertyId) async => const [
  UnitChoice(unitA, 'Apt 3B'),
];

Future<void> _direct(Future<void> Function() action) => action();

Future<void> _declined(Future<void> Function() action) async =>
    throw const ReauthDeclined();

class _Kit(final ExpensesApi server) {
  late final api = FakeApiClient(server.call);
  late final service = ExpensesService(api);

  ExpenseViewModel expense() =>
      ExpenseViewModel(service, _units, agencyOrgId, expenseId);

  List<RecordedCall> writes() =>
      api.calls.where((c) => c.method != 'GET').toList();
}

_Kit _kit([ExpensesApi? server]) => _Kit(server ?? ExpensesApi());

ExpenseInput _input({int total = 150000, ExpenseDocument? document}) =>
    ExpenseInput(
      propertyId: propertyId,
      kind: ExpenseKind.payment,
      categoryTermId: categoryId,
      documentOn: DateTime(2026, 6, 15),
      serviceFrom: DateTime(2026, 6, 1),
      serviceToInclusive: DateTime(2026, 6, 30),
      totalGross: total,
      settlement: ExpenseSettlement.bank,
      document: document,
    );

void main() {
  group('registre', () {
    test('chargé : dépenses annulées comprises', () async {
      final k = _kit();
      final viewModel = ExpenseRegisterViewModel(k.service, agencyOrgId);
      await viewModel.load();
      expect(viewModel.state.dataOrNull, hasLength(2));
    });

    test('filtres envoyés au serveur à chaque changement', () async {
      final k = _kit();
      final viewModel = ExpenseRegisterViewModel(k.service, agencyOrgId);
      await viewModel.load();
      await viewModel.apply(
        ExpenseFilter(
          status: ExpenseStatus.cancelled,
          settlement: ExpenseSettlement.trust,
          propertyId: propertyId,
          from: DateTime(2026, 6, 1),
          to: DateTime(2026, 6, 30),
        ),
      );
      final query = k.api.calls.last.query!;
      expect(query['status'], 'cancelled');
      expect(query['settlement'], 'trust');
      expect(query['property_id'], propertyId);
      expect(query['from'], '2026-06-01');
      expect(query['to'], '2026-07-01');
    });

    test('filtre vidé : plus aucun paramètre de filtre', () async {
      final k = _kit();
      final viewModel = ExpenseRegisterViewModel(k.service, agencyOrgId);
      await viewModel.apply(
        const ExpenseFilter(status: ExpenseStatus.cancelled),
      );
      await viewModel.apply(ExpenseFilter.none);
      expect(k.api.calls.last.query!.containsKey('status'), isFalse);
    });

    test('panne : message du serveur affiché, reprise possible', () async {
      final server = ExpensesApi()
        ..script['GET /charges/expenses'] = [
          refusal(503, 'unavailable', 'Service momentanément indisponible.'),
        ];
      final viewModel = ExpenseRegisterViewModel(
        _kit(server).service,
        agencyOrgId,
      );
      await viewModel.load();
      expect(
        (viewModel.state as Failed<dynamic>).message,
        'Service momentanément indisponible.',
      );
      await viewModel.load();
      expect(viewModel.state, isA<Loaded<dynamic>>());
    });

    test('annulation : motif envoyé avec clé, liste relue', () async {
      final k = _kit();
      final viewModel = ExpenseRegisterViewModel(k.service, agencyOrgId);
      await viewModel.load();
      final expense = viewModel.state.dataOrNull!.first;
      final result = await viewModel.cancel(expense, 'Doublon', _direct);
      expect(result, isA<WriteDone>());
      final post = k.writes().single;
      expect(post.path, '$expensesPath/$expenseId/cancel');
      expect(post.body, {'reason': 'Doublon'});
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(k.api.calls.last.method, 'GET');
    });

    test('annulation refusée : refus conservé, rien de relu', () async {
      final server = ExpensesApi()
        ..script['POST /charges/expenses/$expenseId/cancel'] = [
          twoFactorRequired(),
        ];
      final k = _kit(server);
      final viewModel = ExpenseRegisterViewModel(k.service, agencyOrgId);
      await viewModel.load();
      final result = await viewModel.cancel(
        viewModel.state.dataOrNull!.first,
        'Doublon',
        _direct,
      );
      expect(result, isA<WriteRefused>());
      expect(k.api.calls.last.method, 'POST');
    });
  });

  group('fiche', () {
    test('charge la dépense et les lots du bien', () async {
      final viewModel = _kit().expense();
      await viewModel.load();
      final view = viewModel.state.dataOrNull!;
      expect(view.expense.id, expenseId);
      expect(view.units, hasLength(1));
    });

    test(
      'validation : POST derrière la preuve d’identité, puis relecture',
      () async {
        final server = ExpensesApi()
          ..expense = expenseRecord(status: 'pending_approval', posted: false);
        final k = _kit(server);
        final viewModel = k.expense();
        await viewModel.load();
        var proofs = 0;
        final result = await viewModel.approve((action) async {
          proofs++;
          await action();
        });
        expect(result, isA<WriteDone>());
        expect(proofs, 1);
        expect(k.writes().single.path, '$expensesPath/$expenseId/approve');
        expect(k.writes().single.headers!['Idempotency-Key'], isNotEmpty);
        expect(
          viewModel.state.dataOrNull!.expense.status,
          ExpenseStatus.recorded,
        );
      },
    );

    test(
      'preuve d’identité refusée : aucune écriture, aucun succès affiché',
      () async {
        final k = _kit();
        final viewModel = k.expense();
        await viewModel.load();
        expect(await viewModel.approve(_declined), isA<WriteIgnored>());
        expect(k.writes(), isEmpty);
      },
    );

    test(
      'double authentification absente : message qui dit quoi faire',
      () async {
        final server = ExpensesApi()
          ..script['POST /charges/expenses/$expenseId/approve'] = [
            twoFactorRequired(),
          ];
        final viewModel = _kit(server).expense();
        await viewModel.load();
        final result = await viewModel.approve(_direct);
        expect(result, isA<WriteRefused>());
        expect(
          (result as WriteRefused).message,
          contains('double authentification'),
        );
        expect(result.message, isNot(contains('site')));
      },
    );

    test('annulation : motif envoyé, statut relu', () async {
      final k = _kit();
      final viewModel = k.expense();
      await viewModel.load();
      expect(
        await viewModel.cancel('Facture en double', _direct),
        isA<WriteDone>(),
      );
      expect(k.writes().single.body, {'reason': 'Facture en double'});
      expect(
        viewModel.state.dataOrNull!.expense.status,
        ExpenseStatus.cancelled,
      );
    });

    test('annulation refusée : motif du serveur conservé', () async {
      final server = ExpensesApi()
        ..script['POST /charges/expenses/$expenseId/cancel'] = [
          refusal(
            422,
            'validation_failed',
            'Les données sont invalides.',
            fieldErrors: {
              'reason': ['Le motif est trop court.'],
            },
          ),
        ];
      final viewModel = _kit(server).expense();
      await viewModel.load();
      final result = await viewModel.cancel('abc', _direct);
      expect((result as WriteRefused).fieldErrors['reason'], [
        'Le motif est trop court.',
      ]);
    });

    test('justificatif : envoi multipart puis relecture de la fiche', () async {
      final k = _kit();
      final viewModel = k.expense();
      await viewModel.load();
      final result = await viewModel.attach(
        ExpenseDocument.tryOf(pngHeader())!,
      );
      expect(result, isA<WriteDone>());
      expect(k.writes().single.path, '$expensesPath/$expenseId/files');
      expect(k.api.calls.last.method, 'GET');
    });

    test('double soumission : la seconde demande est ignorée', () async {
      final k = _kit();
      final viewModel = k.expense();
      await viewModel.load();
      final gate = Completer<void>();
      final first = viewModel.cancel('Doublon', (action) async {
        await gate.future;
        await action();
      });
      final second = await viewModel.cancel('Doublon', _direct);
      expect(second, isA<WriteIgnored>());
      gate.complete();
      expect(await first, isA<WriteDone>());
      expect(k.writes(), hasLength(1));
    });

    test(
      'même demande après une panne réseau : même clé d’idempotence',
      () async {
        final server = ExpensesApi()
          ..script['POST /charges/expenses/$expenseId/cancel'] = [
            networkFailure(),
          ];
        final k = _kit(server);
        final viewModel = k.expense();
        await viewModel.load();
        expect(await viewModel.cancel('Doublon', _direct), isA<WriteRefused>());
        expect(await viewModel.cancel('Doublon', _direct), isA<WriteDone>());
        final keys = {
          for (final c in k.writes()) c.headers!['Idempotency-Key'],
        };
        expect(keys, hasLength(1));
      },
    );
  });

  group('saisie', () {
    test('succès : identifiant créé exposé, POST avec clé', () async {
      final k = _kit();
      final viewModel = NewExpenseViewModel(k.service, agencyOrgId);
      final result = await viewModel.record(_input(), _direct);
      expect(result, isA<WriteDone>());
      expect(viewModel.createdId, newExpenseId);
      expect(viewModel.pendingApproval, isFalse);
      expect(k.writes().single.headers!['Idempotency-Key'], isNotEmpty);
    });

    test('dépense en attente de validation signalée', () async {
      final server = ExpensesApi()
        ..created = expenseRecord(
          id: newExpenseId,
          status: 'pending_approval',
          posted: false,
        );
      final viewModel = NewExpenseViewModel(_kit(server).service, agencyOrgId);
      await viewModel.record(_input(), _direct);
      expect(viewModel.pendingApproval, isTrue);
    });

    test('refus 422 : erreurs par champ conservées', () async {
      final server = ExpensesApi()
        ..script['POST /charges/expenses'] = [
          refusal(
            422,
            'validation_failed',
            'Les données sont invalides.',
            fieldErrors: {
              'service_to': ['La fin doit suivre le début.'],
            },
          ),
        ];
      final viewModel = NewExpenseViewModel(_kit(server).service, agencyOrgId);
      final result = await viewModel.record(_input(), _direct);
      expect((result as WriteRefused).fieldErrors['service_to'], isNotEmpty);
      expect(viewModel.createdId, isNull);
    });

    test('doublon (409) : refus affiché, pas de création', () async {
      final server = ExpensesApi()
        ..script['POST /charges/expenses'] = [
          refusal(409, 'expense_duplicate', 'Cette dépense existe déjà.'),
        ];
      final viewModel = NewExpenseViewModel(_kit(server).service, agencyOrgId);
      final result = await viewModel.record(_input(), _direct);
      expect((result as WriteRefused).message, 'Cette dépense existe déjà.');
    });

    test('une demande différente reçoit une nouvelle clé', () async {
      final k = _kit();
      final viewModel = NewExpenseViewModel(k.service, agencyOrgId);
      await viewModel.record(_input(), _direct);
      await viewModel.record(_input(total: 2000), _direct);
      final keys = {for (final c in k.writes()) c.headers!['Idempotency-Key']};
      expect(keys, hasLength(2));
    });
  });
}
