import 'dart:typed_data';

import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_enums.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense_input.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense_overview.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense_queries.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fakes.dart';
import '../regularization/regularization_fixtures.dart';
import 'expenses_fixtures.dart';

ExpenseInput _input({
  ExpenseDocument? document,
  int recoverable = 0,
  String? rubric,
}) => ExpenseInput(
  propertyId: propertyId,
  kind: ExpenseKind.payment,
  categoryTermId: categoryId,
  documentOn: DateTime(2026, 6, 15),
  serviceFrom: DateTime(2026, 6, 1),
  serviceToInclusive: DateTime(2026, 6, 30),
  totalGross: 150000,
  settlement: ExpenseSettlement.bank,
  payeeLabel: 'Veolia Eau',
  reference: '',
  recoverableAmount: recoverable,
  recoverableRubric: rubric,
  document: document,
);

void main() {
  group('Expense', () {
    test('lit une dépense du serveur, montants en unités mineures', () {
      final expense = Expense.fromJson(expenseRecord());
      expect(expense.id, expenseId);
      expect(expense.totalGross.minor, 150000);
      expect(expense.totalGross.currency, 'EUR');
      expect(expense.recoverableAmount.minor, 120000);
      expect(expense.settlement, ExpenseSettlement.bank);
      expect(expense.status, ExpenseStatus.recorded);
      expect(expense.files, [fileId]);
      expect(expense.posted, isTrue);
      expect(expense.serviceTo, DateTime(2025, 7, 1));
      expect(expense.title, 'Veolia Eau');
      expect(expense.cancellable, isTrue);
    });

    test(
      'une dépense annulée ne peut plus être annulée ni recevoir de pièce',
      () {
        final expense = Expense.fromJson(
          expenseRecord(status: 'cancelled', cancelReason: 'Doublon'),
        );
        expect(expense.cancellable, isFalse);
        expect(expense.acceptsFiles, isFalse);
        expect(expense.cancelReason, 'Doublon');
      },
    );

    test('en attente de validation', () {
      final expense = Expense.fromJson(
        expenseRecord(status: 'pending_approval', posted: false),
      );
      expect(expense.awaitsApproval, isTrue);
      expect(expense.posted, isFalse);
    });

    test('un statut inconnu est refusé, pas deviné', () {
      expect(
        () => Expense.fromJson(expenseRecord(status: 'archived')),
        throwsFormatException,
      );
    });

    test('un montant manquant est refusé', () {
      final json = expenseRecord()..remove('total_gross');
      expect(() => Expense.fromJson(json), throwsFormatException);
    });
  });

  group('vue d’ensemble', () {
    test('lit lignes, onglets, chiffres clés et choix', () {
      final overview = ExpensesOverview.fromJson(expenseOverviewJson());
      expect(overview.rows, hasLength(2));
      expect(overview.tabs['to_pay'], 1);
      expect(overview.kpis.spent.minor, 150000);
      expect(overview.kpis.toPay.count, 1);
      expect(overview.kpis.recoverable.minor, 120000);
      expect(overview.totalAmount.minor, 198000);
      expect(overview.choices.properties.single.label, 'Résidence Roy');
      expect(overview.hasMore, isFalse);
    });

    test('distingue la dépense saisie de la facture fournisseur', () {
      final overview = ExpensesOverview.fromJson(expenseOverviewJson());
      final expense = overview.rows.first;
      final invoice = overview.rows.last;
      expect(expense.isSupplierInvoice, isFalse);
      expect(expense.settlement, ExpenseSettlement.bank);
      expect(expense.recoverable!.isNone, isFalse);
      expect(invoice.isSupplierInvoice, isTrue);
      expect(invoice.settlement, isNull);
      expect(invoice.recoverable, isNull);
      expect(invoice.interventionTitle, 'Fuite chaufferie');
      expect(invoice.outstanding!.minor, 48000);
      expect(invoice.state, ExpenseState.toPay);
      expect(invoice.title, 'Plomberie Martin');
    });

    test('fournisseur absent : le libellé retombe sur la référence', () {
      final row = ExpenseRow.fromJson(expenseRowJson(supplier: null));
      expect(row.title, 'F-2025-118');
    });

    test('ajout d’une page : lignes cumulées, pagination du serveur', () {
      final first = ExpensesOverview.fromJson(
        expenseOverviewJson(page: 1, lastPage: 2, total: 3),
      );
      final next = ExpensesOverview.fromJson(
        expenseOverviewJson(
          rows: [expenseRowJson(id: cancelledExpenseId)],
          page: 2,
          lastPage: 2,
          total: 3,
        ),
      );
      expect(first.hasMore, isTrue);
      final all = first.appended(next);
      expect(all.rows, hasLength(3));
      expect(all.hasMore, isFalse);
    });

    test('un état inconnu est refusé', () {
      expect(
        () => ExpenseRow.fromJson(expenseRowJson(state: 'overdue')),
        throwsFormatException,
      );
    });
  });

  group('requêtes', () {
    test('vue d’ensemble : seuls les filtres posés partent au serveur', () {
      expect(const ExpensesQuery().toQuery(), {
        'sort': 'date',
        'direction': 'desc',
        'per_page': 100,
      });
      final query = ExpensesQuery(
        tab: 'to_pay',
        propertyId: propertyId,
        categoryId: categoryId,
        settlement: ExpenseSettlement.cash,
        from: DateTime(2026, 1, 1),
        to: DateTime(2026, 6, 30),
      );
      expect(query.toQuery(), {
        'tab': 'to_pay',
        'property': propertyId,
        'category': categoryId,
        'settlement': 'cash',
        'from': '2026-01-01',
        'to': '2026-06-30',
        'sort': 'date',
        'direction': 'desc',
        'per_page': 100,
      });
      expect(query.hasFilters, isTrue);
      expect(const ExpensesQuery(tab: 'paid').hasFilters, isFalse);
    });

    test('registre : la borne haute envoyée est exclue (lendemain)', () {
      final query = RegisterQuery(
        status: ExpenseStatus.cancelled,
        from: DateTime(2026, 6, 1),
        toInclusive: DateTime(2026, 6, 30),
      );
      expect(query.toQuery(), {
        'status': 'cancelled',
        'from': '2026-06-01',
        'to': '2026-07-01',
      });
      final reset = query.copyWith(clearStatus: true, clearTo: true);
      expect(reset.toQuery(), {'from': '2026-06-01'});
    });
  });

  group('saisie', () {
    test('corps JSON : entiers, fin de service exclue, champs vides omis', () {
      final body = _input().toBody();
      expect(body, {
        'property_id': propertyId,
        'kind': 'payment',
        'category_term_id': categoryId,
        'payee_label': 'Veolia Eau',
        'document_on': '2026-06-15',
        'service_from': '2026-06-01',
        'service_to': '2026-07-01',
        'total_gross': 150000,
        'settlement': 'bank',
      });
      expect((body as Map)['total_gross'], isA<int>());
    });

    test('la rubrique ne part que si un montant est récupérable', () {
      expect(
        _input(rubric: 'water').toFields().containsKey('recoverable_rubric'),
        isFalse,
      );
      final fields = _input(recoverable: 90000, rubric: 'water').toFields();
      expect(fields['recoverable_amount'], 90000);
      expect(fields['recoverable_rubric'], 'water');
    });

    test('jamais de devise, de statut ni de mandant dans la demande', () {
      final keys = _input(recoverable: 1, rubric: 'water').toFields().keys;
      expect(keys, isNot(contains('currency')));
      expect(keys, isNot(contains('status')));
      expect(keys, isNot(contains('mandant_party_id')));
    });

    test('l’empreinte change avec le contenu, pas avec l’instance', () {
      expect(_input().fingerprint, _input().fingerprint);
      expect(_input().fingerprint, isNot(_input(recoverable: 10).fingerprint));
    });
  });

  group('justificatif', () {
    test('le format vient des octets, jamais du nom', () {
      final document = ExpenseDocument.tryOf(pngHeader());
      expect(document, isNotNull);
      expect(document!.mimeType, 'image/png');
      expect(document.fileName, 'justificatif.png');
      expect(document.toMultipart().contentType.toString(), 'image/png');
    });

    test('des octets qui ne sont pas une image sont refusés', () {
      final bytes = Uint8List.fromList('<?php system("x");'.codeUnits);
      expect(ExpenseDocument.tryOf(bytes), isNull);
    });

    test('un PDF est reconnu à sa signature, pas à son nom', () {
      final bytes = Uint8List.fromList('%PDF-1.7 facture'.codeUnits);
      final document = ExpenseDocument.tryOf(bytes, name: 'facture.png');
      expect(document!.isPdf, isTrue);
      expect(document.mimeType, 'application/pdf');
      expect(document.fileName, 'justificatif.pdf');
      expect(document.label, 'facture.png');
      expect(document.toMultipart().contentType.toString(), 'application/pdf');
    });

    test('un fichier vide ou de plus de 10 Mo est refusé', () {
      expect(ExpenseDocument.tryOf(Uint8List(0)), isNull);
      final heavy = Uint8List(ExpenseDocument.maxBytes + 1)
        ..setAll(0, '%PDF-1.7'.codeUnits);
      expect(ExpenseDocument.tryOf(heavy), isNull);
    });

    test('la photo du sélecteur garde un nom neutre à l’envoi', () {
      final PickedPhoto photo = (bytes: pngHeader(), name: 'IMG_0001.jpg');
      expect(
        ExpenseDocument.tryOf(photo.bytes)!.fileName,
        isNot(contains('IMG')),
      );
    });
  });
}
