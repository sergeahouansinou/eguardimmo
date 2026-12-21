import 'package:eguardimmo/features/agency/money/charges/common/models/charges_enums.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/models/charge_key.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/models/exercise.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/models/exercise_input.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/models/source_expense.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/models/statement.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/models/statement_overview.dart';
import 'package:flutter_test/flutter_test.dart';

import 'regularization_fixtures.dart';

void main() {
  group('exercice', () {
    test('liste : entête sans postes ni décomptes', () {
      final exercise = Exercise.fromJson(exerciseJson(status: 'computed'));
      expect(exercise.status, ExerciseStatus.computed);
      expect(exercise.periodEnd, DateTime(2026));
      expect(exercise.lastDay, DateTime(2025, 12, 31));
      expect(exercise.lockVersion, 3);
      expect(exercise.computedAt, isNull);
    });

    test('fiche : postes, sources, relevés et décomptes', () {
      final detail = ExerciseDetail.fromJson(
        exerciseViewJson(
          status: 'computed',
          computed: true,
          items: [
            itemJson(
              key: consumptionKeyId,
              consumptions: [
                {'unit_id': unitA, 'quantity_milli': 12500},
              ],
            ),
          ],
          statements: [statementSummaryJson()],
        ),
      );
      final item = detail.items.single;
      expect(item.amount.minor, 120000);
      expect(item.ownerShare.minor, 20000);
      expect(item.sources.single.kind, SourceKind.expense);
      expect(item.consumptions.single.quantityMilli, 12500);
      expect(detail.statements.single.balance.minor, 15000);
      expect(detail.excluded, isEmpty);
      expect(detail.hasSupplierInvoice, isFalse);
    });

    test('calcul : biens exclus avec leur raison', () {
      final detail = ExerciseDetail.fromJson(computeJson());
      expect(detail.excluded.single.reason, 'flat_rate');
      expect(detail.excluded.single.label, contains('forfait de charges'));
    });

    test('source de facture fournisseur : postes en lecture seule', () {
      final detail = ExerciseDetail.fromJson(
        exerciseViewJson(
          items: [
            itemJson(
              sources: [
                {
                  'kind': 'supplier_invoice',
                  'id': expenseId,
                  'amount': money(1000),
                },
              ],
            ),
          ],
        ),
      );
      expect(detail.hasSupplierInvoice, isTrue);
    });

    test('décompte en échec : reprise signalée', () {
      final detail = ExerciseDetail.fromJson(
        exerciseViewJson(
          statements: [
            statementSummaryJson(
              id: failedStatementId,
              status: 'failed',
              failureReason: 'charges_pdf_unavailable',
            ),
          ],
        ),
      );
      expect(detail.failed.single.failureText, contains('PDF'));
    });

    test('statut inconnu ou champ manquant : refus explicite', () {
      expect(
        () => Exercise.fromJson(exerciseJson(status: 'archived')),
        throwsFormatException,
      );
      final broken = exerciseJson()..remove('period_start');
      expect(() => Exercise.fromJson(broken), throwsFormatException);
    });
  });

  group('décompte', () {
    test('fiche : lignes, pièces et plan', () {
      final statement = Statement.fromJson(
        statementJson(
          plan: {
            'id': keyId,
            'reason': 'Accord écrit',
            'recorded_at': '2026-03-01T09:00:00+00:00',
          },
        ),
      );
      expect(statement.summary.number, 'DEC-2025-0001');
      expect(statement.summary.settlement, StatementSettlement.plan12);
      expect(statement.plan?.reason, 'Accord écrit');
      expect(statement.lines.single.share.minor, 30000);
      expect(statement.files.single.tenantVisible, isFalse);
      expect(statement.canPlan, isFalse);
    });

    test('échelonnement possible : émis, solde dû, sans plan', () {
      final statement = Statement.fromJson(statementJson());
      expect(statement.canPlan, isTrue);
      expect(statement.summary.balanceLabel, 'À payer par le locataire');
      expect(
        Statement.fromJson(statementJson(balance: -500)).summary.balanceLabel,
        'À rendre au locataire',
      );
      expect(Statement.fromJson(statementJson(balance: 0)).canPlan, isFalse);
      expect(
        Statement.fromJson(statementJson(status: 'computed')).canPlan,
        isFalse,
      );
    });
  });

  group('vue d’ensemble des décomptes', () {
    test('lignes, onglets, indicateurs et choix', () {
      final overview = StatementsOverview.fromJson(overviewJson());
      final row = overview.rows.single;
      expect(row.title, 'Camille Hernandez');
      expect(row.state, StatementState.sent);
      expect(row.unitReference, 'Apt 3B');
      expect(overview.tabs['sent'], 1);
      expect(overview.kpis.toClaim.amount.minor, 15000);
      expect(overview.years, [2025, 2024]);
      expect(overview.properties.single.label, 'Résidence Roy');
      expect(overview.hasMore, isFalse);
    });

    test('locataire absent : repli sur le bail', () {
      final json = overviewRowJson()..['tenant'] = null;
      expect(StatementRow.fromJson(json).title, 'BAIL-0012');
    });

    test('pages ajoutées bout à bout', () {
      final first = StatementsOverview.fromJson(
        overviewJson(lastPage: 2, total: 2),
      );
      final second = StatementsOverview.fromJson(
        overviewJson(
          page: 2,
          lastPage: 2,
          total: 2,
          rows: [overviewRowJson(id: failedStatementId)],
        ),
      );
      final all = first.appended(second);
      expect(all.rows, hasLength(2));
      expect(all.page, 2);
      expect(all.hasMore, isFalse);
    });
  });

  group('clés et sources', () {
    test('clé : version courante et poids par lot', () {
      final key = ChargeKey.fromJson(keyJson());
      expect(key.kind, KeyKind.tantiemes);
      expect(key.current?.shares.map((s) => s.weight), [600, 400]);
      expect(key.archived, isFalse);
    });

    test('dépense source', () {
      final expense = SourceExpense.fromJson(expenseJson());
      expect(expense.title, 'Veolia Eau');
      expect(expense.recoverableAmount.minor, 120000);
    });
  });

  group('saisie des postes', () {
    test('quantité décimale en millièmes entiers, sans flottant', () {
      expect(QuantityParser.parseMilli('12,5'), 12500);
      expect(QuantityParser.parseMilli('0.001'), 1);
      expect(QuantityParser.parseMilli('3'), 3000);
      expect(QuantityParser.parseMilli('1 250,125'), 1250125);
      expect(QuantityParser.parseMilli('0'), isNull);
      expect(QuantityParser.parseMilli('1,2345'), isNull);
      expect(QuantityParser.parseMilli('abc'), isNull);
      expect(QuantityParser.format(12500), '12,5');
      expect(QuantityParser.format(3000), '3');
    });

    test('poste en JSON : montant retenu en unités mineures', () {
      const draft = ItemDraft(
        label: ' Eau ',
        rubric: 'water',
        keyId: keyId,
        unitId: null,
        sources: [SourceDraft(expenseId, amountText: '850,50')],
      );
      final json = draft.toJson('EUR', consumption: false)!;
      expect(json['label'], 'Eau');
      expect(json['unit_id'], isNull);
      expect(json['sources'], [
        {'kind': 'expense', 'id': expenseId, 'amount': 85050},
      ]);
      expect(json['consumptions'], isEmpty);
    });

    test('source sans montant : tout le récupérable (pas de clé amount)', () {
      const draft = ItemDraft(
        label: 'Eau',
        rubric: 'water',
        keyId: keyId,
        unitId: null,
        sources: [SourceDraft(expenseId)],
      );
      final sources =
          draft.toJson('EUR', consumption: false)!['sources']! as List<Object?>;
      expect(
        (sources.single! as Map<String, Object?>).containsKey('amount'),
        isFalse,
      );
    });

    test(
      'relevés de consommation : millièmes, refus d’une saisie illisible',
      () {
        const draft = ItemDraft(
          label: 'Eau',
          rubric: 'water',
          keyId: consumptionKeyId,
          unitId: null,
          sources: [SourceDraft(expenseId)],
          consumptions: {unitA: '12,5', unitB: '7'},
        );
        expect(draft.toJson('EUR', consumption: true)!['consumptions'], [
          {'unit_id': unitA, 'quantity_milli': 12500},
          {'unit_id': unitB, 'quantity_milli': 7000},
        ]);
        const broken = ItemDraft(
          label: 'Eau',
          rubric: 'water',
          keyId: consumptionKeyId,
          unitId: null,
          sources: [SourceDraft(expenseId, amountText: 'dix')],
        );
        expect(broken.toJson('EUR', consumption: false), isNull);
      },
    );

    test('poste relu depuis l’exercice : montants réaffichables', () {
      final detail = ExerciseDetail.fromJson(exerciseViewJson());
      final draft = ItemDraft.fromItem(detail.items.single, 'EUR');
      expect(draft.sources.single.amountText, '1200,00');
      expect(draft.keyId, keyId);
    });
  });
}
