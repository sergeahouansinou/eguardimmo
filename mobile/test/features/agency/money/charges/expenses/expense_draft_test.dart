import 'dart:typed_data';

import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_enums.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense_draft.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense_input.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fakes.dart';
import '../regularization/regularization_fixtures.dart';
import 'expenses_fixtures.dart';

final _today = DateTime(2026, 12, 21);

ExpenseDraft _complete() => ExpenseDraft()
  ..propertyId = propertyId
  ..categoryId = categoryId
  ..payee = 'Plomberie Lecoq'
  ..documentOn = DateTime(2026, 11, 14)
  ..serviceFrom = DateTime(2026, 11, 1)
  ..serviceTo = DateTime(2026, 11, 30)
  ..total = '480,00'
  ..settlement = ExpenseSettlement.ownFundsAdvance;

void main() {
  group('champs requis', () {
    test('brouillon vide : sept champs requis', () {
      expect(ExpenseDraft().missingRequired(), 7);
    });

    test('brouillon complet : plus aucun', () {
      expect(_complete().missingRequired(), 0);
    });

    test('relevé du syndic : le lot devient requis', () {
      final draft = _complete()..kind = ExpenseKind.coOwnershipStatement;
      expect(draft.missingRequired(), 1);
      draft.unitId = unitA;
      expect(draft.missingRequired(), 0);
    });
  });

  group('validation', () {
    test('brouillon vide : un message par champ requis', () {
      final errors = ExpenseDraft().validate('EUR', _today);
      expect(errors.property, 'Choisissez le bien.');
      expect(errors.category, 'Choisissez le type de dépense.');
      expect(errors.payee, 'Indiquez le bénéficiaire.');
      expect(errors.documentOn, 'Indiquez la date de la pièce.');
      expect(errors.period, 'Indiquez le début et la fin du service.');
      expect(errors.total, 'Le montant doit être supérieur à 0.');
    });

    test('brouillon complet : aucune erreur', () {
      expect(_complete().validate('EUR', _today).any, isFalse);
    });

    test('la TVA ne dépasse pas le montant TTC', () {
      final draft = _complete()..tax = '480,01';
      expect(
        draft.validate('EUR', _today).tax,
        'La TVA ne peut pas dépasser le montant TTC.',
      );
    });

    test('la fin du service peut être le même jour, pas la veille', () {
      final draft = _complete()..serviceTo = DateTime(2026, 11, 1);
      expect(draft.validate('EUR', _today).period, isNull);
      draft.serviceTo = DateTime(2026, 10, 31);
      expect(
        draft.validate('EUR', _today).period,
        'La fin du service doit suivre son début.',
      );
    });

    test('le paiement ne précède pas la pièce ni ne vient du futur', () {
      final draft = _complete()..paidOn = DateTime(2026, 11, 13);
      expect(
        draft.validate('EUR', _today).paidOn,
        'La date de paiement doit suivre la date de la pièce.',
      );
      draft.paidOn = DateTime(2026, 12, 22);
      expect(draft.validate('EUR', _today).paidOn, isNotNull);
      draft.paidOn = DateTime(2026, 12, 21);
      expect(draft.validate('EUR', _today).paidOn, isNull);
    });

    test('une pièce datée du futur est incohérente', () {
      final draft = _complete()..documentOn = DateTime(2026, 12, 22);
      expect(
        draft.validate('EUR', _today).documentOn,
        ExpenseDraft.dateMessage,
      );
    });

    test('récupérable : montant et rubrique requis, plafonné au montant', () {
      final draft = _complete()..recoverable = true;
      var errors = draft.validate('EUR', _today);
      expect(errors.recoverable, 'Indiquez la part récupérable.');
      expect(errors.rubric, 'Choisissez la rubrique récupérable de la liste.');
      draft
        ..recoverableAmount = '500'
        ..rubric = 'water';
      errors = draft.validate('EUR', _today);
      expect(
        errors.recoverable,
        'La part récupérable ne peut pas dépasser le montant.',
      );
      draft.recoverableAmount = '120';
      expect(draft.validate('EUR', _today).recoverable, isNull);
    });

    test('justificatif exigé pour les fonds du mandant, pas pour l’avance', () {
      final draft = _complete();
      expect(draft.validate('EUR', _today).document, isNull);
      draft.settlement = ExpenseSettlement.trust;
      expect(
        draft.validate('EUR', _today).document,
        'Une pièce justificative est obligatoire.',
      );
      draft.document = ExpenseDocument.tryOf(pngHeader());
      expect(draft.validate('EUR', _today).document, isNull);
    });

    test('justificatif exigé dès qu’une part est récupérable', () {
      final draft = _complete()
        ..recoverable = true
        ..recoverableAmount = '100'
        ..rubric = 'water';
      expect(draft.validate('EUR', _today).document, isNotNull);
    });

    test('FCFA : pas de décimale acceptée', () {
      final draft = _complete()..total = '480,50';
      expect(
        draft.validate('XOF', _today).total,
        'Le montant doit être supérieur à 0.',
      );
      draft.total = '480000';
      expect(draft.validate('XOF', _today).total, isNull);
    });
  });

  group('envoi', () {
    test('montants en unités mineures, fin de service inclusive', () {
      final input = _complete().toInput('EUR')!;
      expect(input.totalGross, 48000);
      expect(input.serviceToInclusive, DateTime(2026, 11, 30));
      expect(input.settlement, ExpenseSettlement.ownFundsAdvance);
      final fields = input.toFields();
      expect(fields['service_to'], '2026-12-01');
      expect(fields['total_gross'], 48000);
    });

    test('relevé du syndic : règlement « none » et lot envoyé', () {
      final draft = _complete()
        ..kind = ExpenseKind.coOwnershipStatement
        ..unitId = unitA
        ..settlement = ExpenseSettlement.trust;
      final fields = draft.toInput('EUR')!.toFields();
      expect(fields['settlement'], 'none');
      expect(fields['unit_id'], unitA);
      expect(fields['kind'], 'co_ownership_statement');
    });

    test('lot d’un autre bien jamais envoyé pour une dépense payée', () {
      final draft = _complete()..unitId = unitA;
      expect(draft.toInput('EUR')!.toFields().containsKey('unit_id'), isFalse);
    });

    test('rubrique omise tant que rien n’est récupérable', () {
      final draft = _complete()
        ..rubric = 'water'
        ..recoverable = false;
      expect(
        draft.toInput('EUR')!.toFields().containsKey('recoverable_rubric'),
        isFalse,
      );
    });

    test('saisie incomplète : pas de demande', () {
      expect(ExpenseDraft().toInput('EUR'), isNull);
    });

    test('la copie ne partage rien avec l’original', () {
      final original = _complete();
      final copy = original.copy()..payee = 'Autre';
      expect(original.payee, 'Plomberie Lecoq');
      expect(copy.total, '480,00');
    });
  });

  group('refus du serveur', () {
    test('complète les messages, sans écraser ceux de la saisie', () {
      const refused = WriteRefused(
        'Les données sont invalides.',
        fieldErrors: {
          'total_gross': ['Le total est trop élevé.'],
          'category_term_id': ['Catégorie refusée.'],
          'service_to': ['Fin refusée.'],
        },
      );
      final errors = const ExpenseDraftErrors(
        category: 'Choisissez le type de dépense.',
      ).withRefusal(refused);
      expect(errors.category, 'Choisissez le type de dépense.');
      expect(errors.total, 'Le total est trop élevé.');
      expect(errors.period, 'Fin refusée.');
      expect(errors.property, isNull);
    });

    test('sans refus : inchangé', () {
      expect(ExpenseDraftErrors.none.withRefusal(null).any, isFalse);
    });
  });

  test('un justificatif refuse des octets quelconques', () {
    expect(ExpenseDocument.tryOf(Uint8List.fromList([1, 2, 3])), isNull);
  });
}
