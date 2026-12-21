import 'package:eguardimmo/core/models/money.dart';
import 'package:eguardimmo/features/agency/money/models/money_access.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/batch_context.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/closing.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/fee_simulation.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/fee_statement.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/mandant_payout_detail.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/name_book.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/owner_funds_access.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/owner_funds_enums.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/payout_batch.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/payout_evaluation.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/payout_hold.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/payout_request.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/payouts_overview.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/percent_parser.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/trust.dart';
import 'package:flutter_test/flutter_test.dart';

import 'owner_funds_fixtures.dart';

void main() {
  group('lots', () {
    test('lot avec lignes : statuts, montants et droits d’action', () {
      final batch = PayoutBatch.fromJson(
        batchJson(
          items: [
            itemJson(),
            itemJson(id: otherItemId, status: 'excluded', exclusion: 'manual'),
          ],
        ),
      );
      expect(batch.title, 'RV-2026-0012');
      expect(batch.isDraft, isTrue);
      expect(batch.canExport, isFalse);
      expect(batch.items, hasLength(2));
      expect(batch.items!.first.net, const Money(125000, 'EUR'));
      expect(batch.items!.first.canToggle, isTrue);
      expect(batch.items!.last.exclusionReason, ExclusionReason.manual);
      expect(batch.items!.last.canToggle, isTrue);
    });

    test('lot validé : export permis, ligne payée peut être retournée', () {
      final batch = PayoutBatch.fromJson(
        batchJson(
          status: 'validated',
          items: [itemJson(status: 'paid', reference: 'VIR-1')],
        ),
      );
      expect(batch.canExport, isTrue);
      expect(batch.canCancel, isTrue);
      expect(batch.items!.single.canReturn, isTrue);
      expect(batch.items!.single.executedOn, DateTime(2026, 12, 18));
    });

    test('statut inconnu : refusé, jamais deviné', () {
      expect(
        () => PayoutBatch.fromJson(batchJson(status: 'inconnu')),
        throwsFormatException,
      );
    });

    test('ligne remplacée dans le lot sans toucher aux autres', () {
      final batch = PayoutBatch.fromJson(
        batchJson(
          items: [
            itemJson(),
            itemJson(id: otherItemId),
          ],
        ),
      );
      final updated = batch.withItem(
        PayoutItem.fromJson(itemJson(status: 'excluded', exclusion: 'manual')),
      );
      expect(updated.items!.first.status, ItemStatus.excluded);
      expect(updated.items!.last.status, ItemStatus.included);
    });
  });

  group('aperçu et vue des reversements', () {
    test('aperçu : comptes reversibles et bloqués', () {
      final preview = PayoutPreview.fromJson(previewJson(truncated: true));
      expect(preview.truncated, isTrue);
      expect(preview.accounts.first.isReversible, isTrue);
      expect(preview.accounts.last.exclusionReason, ExclusionReason.activeHold);
      expect(preview.accounts.first.net.minor, 125000);
    });

    test('vue du mois : noms, KPI et dernier lot exécuté', () {
      final overview = PayoutsOverview.fromJson(overviewJson());
      expect(overview.names[mandantId], 'Claire Martin');
      expect(overview.toPay, const Money(125000, 'EUR'));
      expect(overview.lastRun!.number, 'RV-2026-0011');
      expect(overview.rows.last.blockedReason, BlockedReason.activeHold);
      expect(overview.unpaid.installments, 1);
    });

    test('contexte du lot : lignes par identifiant et contrôles', () {
      final context = BatchContext.fromJson(batchContextJson());
      expect(context.lines[itemId]!.mandant.name, 'Claire Martin');
      expect(context.controls.fundsCovered, isTrue);
      expect(context.totalFees, const Money(12000, 'EUR'));
    });

    test('compte du mandant : calcul, lots et compte rendu', () {
      final detail = MandantPayoutDetail.fromJson(mandantDetailJson());
      expect(detail.units.single.tenants, ['Camille Hernandez']);
      expect(detail.calculation.net, const Money(125000, 'EUR'));
      expect(detail.report!.hasPdf, isTrue);
      expect(
        MandantPayoutDetail.fromJson(mandantDetailJson(reportStatus: 'draft'))
            .report!
            .hasPdf,
        isFalse,
      );
    });
  });

  group('retenues, honoraires, fonds de tiers', () {
    test('retenue : réserve chiffrée, levée détectée', () {
      expect(PayoutHold.fromJson(holdJson()).isActive, isTrue);
      expect(PayoutHold.fromJson(holdJson(released: true)).isActive, isFalse);
      expect(PayoutHold.fromJson(holdJson()).amount!.minor, 50000);
    });

    test('honoraires : taux en points de base sans flottant', () {
      final fee = FeeStatement.fromJson(feeJson());
      expect(fee.rateText, '7,5 %');
      expect(FeeStatement.percentText(800), '8 %');
      expect(fee.total, const Money(12330, 'EUR'));
    });

    test('taux saisi : converti en points de base, borné à 100 %', () {
      expect(PercentParser.toBasisPoints('8'), 800);
      expect(PercentParser.toBasisPoints('7,5 %'), 750);
      expect(PercentParser.toBasisPoints('7.25'), 725);
      expect(PercentParser.toBasisPoints('100'), 10000);
      expect(PercentParser.toBasisPoints('100,01'), isNull);
      expect(PercentParser.toBasisPoints('abc'), isNull);
      expect(PercentParser.format(750), '7,50');
      expect(PercentParser.format(800), '8');
    });

    test('simulation : écarts et totaux, ou absence de mois clos', () {
      final simulation = FeeSimulation.fromJson(simulationJson());
      expect(simulation.months.single.differenceTotal!.minor, 822);
      expect(simulation.totals!.simulatedTotal.minor, 13152);
      final empty = FeeSimulation.fromJson({
        'data': <Object?>[],
        'meta': {'reason': 'no_closed_period', 'totals': null},
      });
      expect(empty.noClosedPeriod, isTrue);
      expect(empty.months, isEmpty);
    });

    test('mandat actif : conditions et nom anonymisé masqué', () {
      final mandate = FeeMandate.fromJson(mandateJson());
      expect(mandate.basisPoints, 800);
      expect(mandate.minimum!.minor, 5000);
      expect(mandate.taxMode, FeeTaxMode.exclTax);
      final anonymous = mandateJson()
        ..['mandant'] = {'display_name': 'x', 'is_anonymized': true};
      expect(FeeMandate.fromJson(anonymous).mandantName, 'Mandant anonymisé');
    });

    test('couverture, apport et prélèvement', () {
      expect(
        TrustCoverage.fromJson(
          (coverageJson(covered: false)['data']! as Map<String, Object?>),
        ).covered,
        isFalse,
      );
      expect(TrustDeposit.fromJson(depositJson()).canConfirm, isTrue);
      expect(
        TrustDeposit.fromJson(depositJson(status: 'confirmed')).canConfirm,
        isFalse,
      );
      expect(
        TrustTransfer.fromJson(transferJson()).direction,
        TransferDirection.withdrawFees,
      );
    });
  });

  group('clôture et demandes de compte', () {
    test('étapes et blocages : clôture possible seulement sans blocage', () {
      final open = ClosingChecklist.fromJson(closingJson());
      expect(open.doneCount, 2);
      expect(open.canClose, isTrue);
      final blocked = ClosingChecklist.fromJson(
        closingJson(blockers: ['trust_funds_gap']),
      );
      expect(blocked.canClose, isFalse);
      expect(blocked.blockers.single, ClosingBlocker.trustFundsGap);
      expect(
        ClosingChecklist.fromJson(closingJson(closed: true)).canClose,
        isFalse,
      );
    });

    test('blocage inconnu : refusé', () {
      expect(
        () => ClosingChecklist.fromJson(closingJson(blockers: ['autre'])),
        throwsFormatException,
      );
    });

    test('périodes closes : plus récente d’abord', () {
      final periods = ClosedPeriod.list({
        'data': [periodJson('2026-09'), periodJson('2026-11')],
      });
      expect(periods.first.month, '2026-11');
    });

    test('demande : décision possible seulement en attente', () {
      expect(PayoutAccountRequest.fromJson(requestJson()).canDecide, isTrue);
      final approved = PayoutAccountRequest.fromJson(
        requestJson(status: 'approved'),
      );
      expect(approved.canDecide, isFalse);
      expect(approved.hasProof, isTrue);
      expect(approved.lockVersion, 2);
    });
  });

  group('droits et noms', () {
    test('rôle propriétaire : préparation et actions sensibles', () {
      final access = OwnerFundsAccess.from(
        MoneyAccess.fromJson(rolesJson()['data']! as Map<String, Object?>),
      );
      expect(access.canPrepare, isTrue);
      expect(access.canSensitive, isTrue);
    });

    test('rôle gestionnaire : préparation sans action sensible', () {
      final access = OwnerFundsAccess.from(
        MoneyAccess.fromJson(
          rolesJson(funds: 'prepare', sensitive: 'none')['data']!
              as Map<String, Object?>,
        ),
      );
      expect(access.canPrepare, isTrue);
      expect(access.canSensitive, isFalse);
    });

    test('noms : introuvables comptés et signalés', () {
      const book = NameBook({'a': 'Claire'}, missing: 2);
      expect(book.of('a'), 'Claire');
      expect(book.of('b'), 'Mandant');
      expect(book.notice, contains('2 noms'));
      expect(NameBook.empty.notice, isNull);
    });
  });
}
