import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_choices.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_enums.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense_input.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/viewmodels/expense_form_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fakes.dart';
import '../regularization/regularization_fixtures.dart';
import 'expenses_fixtures.dart';

final _choices = ChargesChoices(
  currency: 'EUR',
  properties: const [PropertyChoice(propertyId, 'Résidence Roy')],
  categories: const [
    TermChoice(categoryId, 'water_supply', 'Eau', semanticKey: 'expense.water'),
    TermChoice(
      statementCategoryId,
      'co_ownership',
      'Charges de copropriété',
      semanticKey: ExpenseFormController.statementKey,
    ),
  ],
  rubrics: const [TermChoice('r1', 'water', 'Eau')],
);

ExpenseFormController _form({
  bool thirdParty = false,
  Expense? latest,
  ApiException? latestFailure,
  List<UnitChoice> units = const [UnitChoice(unitA, 'Apt 3B')],
}) => ExpenseFormController(
  _choices,
  DateTime(2026, 12, 21),
  (_) async => units,
  () async {
    if (latestFailure case final ApiException failure) throw failure;
    return latest;
  },
  thirdParty: thirdParty,
)..useDefaultSettlement();

void main() {
  group('règlements proposés', () {
    test('gestionnaire : seulement « payée par le propriétaire »', () {
      final form = _form();
      expect(form.settlements, [ExpenseSettlement.paidByOwner]);
      expect(form.draft.settlement, ExpenseSettlement.paidByOwner);
    });

    test(
      'comptable : fonds du mandant par défaut, puis avance, puis propriétaire',
      () {
        final form = _form(thirdParty: true);
        expect(form.settlements, [
          ExpenseSettlement.trust,
          ExpenseSettlement.ownFundsAdvance,
          ExpenseSettlement.paidByOwner,
        ]);
        expect(form.draft.settlement, ExpenseSettlement.trust);
      },
    );
  });

  group('nature de la pièce', () {
    test('relevé du syndic : catégorie verrouillée, règlement « none »', () {
      final form = _form()..setKind(ExpenseKind.coOwnershipStatement);
      expect(form.draft.categoryId, statementCategoryId);
      expect(form.draft.effectiveSettlement, ExpenseSettlement.none);
      expect(form.paymentCategories.map((c) => c.id), [categoryId]);
      expect(form.proofRequired, isTrue);
    });

    test('retour à une dépense payée : catégorie du relevé retirée', () {
      final form = _form()
        ..setKind(ExpenseKind.coOwnershipStatement)
        ..setKind(ExpenseKind.payment);
      expect(form.draft.categoryId, isNull);
    });

    test('sans catégorie « relevé » au catalogue : saisie bloquée et dite', () {
      final form = ExpenseFormController(
        ChargesChoices(
          currency: 'EUR',
          properties: _choices.properties,
          categories: const [TermChoice(categoryId, 'water_supply', 'Eau')],
          rubrics: const [],
        ),
        DateTime(2026, 12, 21),
        (_) async => const [],
        () async => null,
        thirdParty: false,
      )..setKind(ExpenseKind.coOwnershipStatement);
      expect(form.canSubmit, isFalse);
      expect(form.errors.category, contains('relevé du syndic'));
      expect(form.submit(), isNull);
    });
  });

  group('lots', () {
    test('choisir un bien charge ses lots', () async {
      final form = _form();
      await form.chooseProperty(propertyId);
      expect(form.draft.propertyId, propertyId);
      expect(form.units.single.reference, 'Apt 3B');
    });

    test('changer de bien efface le lot choisi', () async {
      final form = _form();
      await form.chooseProperty(propertyId);
      form.draft.unitId = unitA;
      await form.chooseProperty(propertyId);
      expect(form.draft.unitId, isNull);
    });
  });

  group('envoi', () {
    test('saisie incomplète : erreurs montrées, aucun envoi', () {
      final form = _form();
      expect(form.errors.any, isFalse);
      expect(form.submit(), isNull);
      expect(form.tried, isTrue);
      expect(form.errors.property, 'Choisissez le bien.');
    });

    test('un refus du serveur est rattaché au champ, effacé à la saisie', () {
      final form = _form()
        ..refuse(
          const WriteRefused(
            'Invalide.',
            fieldErrors: {
              'total_gross': ['Le total est trop élevé.'],
            },
          ),
        );
      expect(form.errors.total, 'Le total est trop élevé.');
      form.edit((draft) => draft.total = '10');
      expect(form.errors.total, isNull);
    });

    test('décocher « récupérable » vide part et rubrique', () {
      final form = _form()
        ..setRecoverable(true)
        ..edit((d) => d.rubric = 'water');
      form.recoverable.text = '100';
      form.setRecoverable(false);
      expect(form.draft.rubric, isNull);
      expect(form.recoverable.text, isEmpty);
      expect(form.draft.recoverableMinor('EUR'), 0);
    });
  });

  group('remplir plus vite', () {
    test(
      '« refaire » reprend bien, type et bénéficiaire, puis s’annule',
      () async {
        final latest = Expense.fromJson(expenseRecord());
        final form = _form(latest: latest);
        await form.repeatLatest();
        expect(form.draft.propertyId, propertyId);
        expect(form.draft.categoryId, categoryId);
        expect(form.draft.payee, 'Veolia Eau');
        expect(form.payee.text, 'Veolia Eau');
        expect(form.canUndo, isTrue);
        form.undoQuick();
        expect(form.draft.propertyId, isNull);
        expect(form.draft.payee, isEmpty);
        expect(form.payee.text, isEmpty);
        expect(form.quickMessage, isNull);
      },
    );

    test(
      '« refaire » sans dépense précédente : dit qu’il n’y en a pas',
      () async {
        final form = _form();
        await form.repeatLatest();
        expect(form.quickMessage, 'Aucune dépense précédente à reprendre.');
        expect(form.quickFailed, isFalse);
        expect(form.canUndo, isFalse);
      },
    );

    test('« refaire » en panne : message du serveur, pas de reprise', () async {
      final form = _form(
        latestFailure: const ApiException(
          statusCode: 503,
          message: 'Service momentanément indisponible.',
        ),
      );
      await form.repeatLatest();
      expect(form.quickMessage, 'Service momentanément indisponible.');
      expect(form.quickFailed, isTrue);
      expect(form.draft.propertyId, isNull);
    });

    test('pièce jointe annulable, justificatif retirable', () {
      final form = _form();
      final document = ExpenseDocument.tryOf(pngHeader())!;
      form.attachProof(document, message: 'Photo jointe.');
      expect(form.draft.document, document);
      expect(form.canUndo, isTrue);
      form.undoQuick();
      expect(form.draft.document, isNull);
      form.attachProof(document);
      expect(form.canUndo, isFalse);
      form.removeProof();
      expect(form.draft.document, isNull);
    });
  });
}
