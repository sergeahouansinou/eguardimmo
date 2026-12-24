import 'package:eguardimmo/features/agency/money/charges/common/models/charges_choices.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_enums.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense_filter.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense_listing.dart';
import 'package:flutter_test/flutter_test.dart';

import '../regularization/regularization_fixtures.dart';
import 'expenses_fixtures.dart';

final _choices = ChargesChoices(
  currency: 'EUR',
  properties: const [PropertyChoice(propertyId, 'Résidence Roy')],
  categories: const [TermChoice(categoryId, 'water_supply', 'Eau')],
  rubrics: const [],
);

Expense _expense({
  String id = expenseId,
  String status = 'recorded',
  String day = '2025-06-15',
  int total = 150000,
  String? payee,
}) {
  final json = expenseRecord(id: id, status: status, total: total)
    ..['document_on'] = day;
  if (payee != null) json['payee_label'] = payee;
  return Expense.fromJson(json);
}

void main() {
  group('liste affichée', () {
    test('total des seules dépenses non annulées', () {
      final listing = ExpenseListing.build([
        _expense(total: 150000),
        _expense(id: cancelledExpenseId, status: 'cancelled', total: 99900),
        _expense(id: newExpenseId, total: 25050),
      ], _choices);
      expect(listing.items, hasLength(3));
      expect(listing.total!.minor, 175050);
      expect(listing.summary, startsWith('3 dépenses · '));
      expect(listing.summary, matches(RegExp(r'1\D750,50')));
    });

    test(
      'liste vide : zéro dépense, total à zéro dans la devise du serveur',
      () {
        final listing = ExpenseListing.build(const [], _choices);
        expect(listing.total!.minor, 0);
        expect(listing.summary, startsWith('0 dépense · '));
      },
    );

    test('tout annulé : total à zéro', () {
      final listing = ExpenseListing.build([
        _expense(status: 'cancelled'),
      ], _choices);
      expect(listing.total!.minor, 0);
    });

    test('recherche sur bénéficiaire, catégorie, bien et référence', () {
      final all = [
        _expense(payee: 'Plomberie Lecoq'),
        _expense(id: newExpenseId, payee: 'Électricité Sud'),
      ];
      List<String> ids(String search) => [
        for (final e in ExpenseListing.build(
          all,
          _choices,
          search: search,
        ).items)
          e.id,
      ];
      expect(ids('lecoq'), [expenseId]);
      expect(ids('  SUD '), [newExpenseId]);
      expect(ids('eau'), hasLength(2));
      expect(ids('résidence'), hasLength(2));
      expect(ids('f-2025'), hasLength(2));
      expect(ids('introuvable'), isEmpty);
    });

    test('tri : récentes, anciennes, montant, stable à égalité', () {
      final all = [
        _expense(id: 'a', day: '2025-06-10', total: 100),
        _expense(id: 'b', day: '2025-06-20', total: 300),
        _expense(id: 'c', day: '2025-06-20', total: 200),
      ];
      List<String> order(ExpenseSort sort) => [
        for (final e in ExpenseListing.build(all, _choices, sort: sort).items)
          e.id,
      ];
      expect(order(ExpenseSort.recent), ['b', 'c', 'a']);
      expect(order(ExpenseSort.oldest), ['a', 'b', 'c']);
      expect(order(ExpenseSort.amount), ['b', 'c', 'a']);
    });
  });

  group('filtre', () {
    test('aucun filtre : rien d’actif', () {
      expect(ExpenseFilter.none.activeCount, 0);
      expect(ExpenseFilter.none.isActive, isFalse);
      expect(ExpenseFilter.none.query.toQuery(), isEmpty);
    });

    test('chaque critère posé compte, le tri par défaut non', () {
      final filter = ExpenseFilter(
        propertyId: propertyId,
        status: ExpenseStatus.cancelled,
        settlement: ExpenseSettlement.trust,
        from: DateTime(2026, 1, 1),
        to: DateTime(2026, 1, 31),
        sort: ExpenseSort.amount,
      );
      expect(filter.activeCount, 6);
      expect(const ExpenseFilter(sort: ExpenseSort.recent).activeCount, 0);
    });

    test('période inversée détectée, bornes égales acceptées', () {
      expect(
        ExpenseFilter(
          from: DateTime(2026, 2, 1),
          to: DateTime(2026, 1, 1),
        ).datesInverted,
        isTrue,
      );
      expect(
        ExpenseFilter(
          from: DateTime(2026, 1, 1),
          to: DateTime(2026, 1, 1),
        ).datesInverted,
        isFalse,
      );
    });
  });
}
