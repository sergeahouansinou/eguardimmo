import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/commands.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/owner_funds_enums.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/payout_batch.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/payout_request.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/services/holds_fees_service.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/services/owner_funds_reporting_service.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/services/payout_request_service.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/services/payout_service.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/services/trust_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'owner_funds_fixtures.dart';

({FakeApiClient api, OwnerFundsApi server}) _open([OwnerFundsApi? server]) {
  final backend = server ?? OwnerFundsApi();
  return (api: FakeApiClient(backend.call), server: backend);
}

PayoutItem _item() => PayoutItem.fromJson(itemJson(status: 'pending'));

PayoutBatch _batch() => PayoutBatch.fromJson(batchJson(status: 'validated'));

void main() {
  group('reversements', () {
    test('aperçu : chemin et plafond demandés', () async {
      final s = _open();
      final preview = await PayoutService(s.api).preview(agencyOrgId);
      expect(s.api.calls.single.path, '$fundsBase/payouts/preview');
      expect(s.api.calls.single.query, {'limit': 50});
      expect(preview.accounts, hasLength(2));
    });

    test('lots et lot : listes par curseur puis fiche avec lignes', () async {
      final s = _open();
      final service = PayoutService(s.api);
      expect(await service.batches(agencyOrgId), hasLength(1));
      expect(s.api.calls.single.query, {'per_page': 100});
      final batch = await service.batch(agencyOrgId, batchId);
      expect(batch.items, hasLength(2));
    });

    test('identifiant invalide : refusé avant toute requête', () {
      final s = _open();
      expect(
        () => PayoutService(s.api).batch(agencyOrgId, '../x'),
        throwsFormatException,
      );
      expect(s.api.calls, isEmpty);
    });

    test('génération : mandants et clé d’idempotence envoyés', () async {
      final s = _open(OwnerFundsApi(onWrite: (_) => {'data': batchJson()}));
      await PayoutService(s.api)
          .create(agencyOrgId, [mandantId], key: 'cle-lot-0001');
      final call = s.api.calls.single;
      expect(call.method, 'POST');
      expect(call.path, '$fundsBase/batches');
      expect(call.body, {
        'mandant_ids': [mandantId],
      });
      expect(call.headers, {'Idempotency-Key': 'cle-lot-0001'});
    });

    test('inclure et exclure : version du lot jointe', () async {
      final s = _open(OwnerFundsApi(onWrite: (_) => {'data': batchJson()}));
      final batch = PayoutBatch.fromJson(batchJson(items: [itemJson()]));
      final item = batch.items!.single;
      await PayoutService(
        s.api,
      ).toggle(agencyOrgId, batch, item, include: false, key: 'cle-excl-001');
      expect(
        s.api.calls.single.path,
        '$fundsBase/batches/$batchId/items/$itemId/exclude',
      );
      expect(s.api.calls.single.body, {'lock_version': 3});
    });

    test('validation et annulation : version et motif', () async {
      final s = _open(OwnerFundsApi(onWrite: (_) => {'data': batchJson()}));
      final service = PayoutService(s.api);
      await service.validate(agencyOrgId, _batch(), key: 'cle-valid-01');
      await service.cancel(
        agencyOrgId,
        _batch(),
        'Compte à corriger',
        key: 'cle-annul-01',
      );
      expect(s.api.calls.first.path, '$fundsBase/batches/$batchId/validate');
      expect(s.api.calls.first.body, {'lock_version': 3});
      expect(s.api.calls.last.body, {
        'reason': 'Compte à corriger',
        'lock_version': 3,
      });
      expect(s.api.calls.last.headers, {'Idempotency-Key': 'cle-annul-01'});
    });

    test('exécution, échec et retour : corps et clé par ligne', () async {
      final s = _open(
        OwnerFundsApi(onWrite: (_) => {'data': itemJson(status: 'paid')}),
      );
      final service = PayoutService(s.api);
      await service.execute(
        agencyOrgId,
        _item(),
        ExecuteCommand(
          executedOn: DateTime(2026, 12, 18),
          reference: 'VIR-1218',
          acknowledgeAccountChange: true,
        ),
        key: 'cle-exec-001',
      );
      await service.fail(
        agencyOrgId,
        _item(),
        'IBAN refusé',
        key: 'cle-fail-01',
      );
      await service.returned(
        agencyOrgId,
        _item(),
        'Compte clôturé',
        key: 'cle-ret-001',
      );
      final base = '$fundsBase/batches/$batchId/items/$itemId';
      expect(s.api.calls.map((c) => c.path), [
        '$base/execute',
        '$base/fail',
        '$base/return',
      ]);
      expect(s.api.calls.first.body, {
        'executed_on': '2026-12-18',
        'reference': 'VIR-1218',
        'acknowledge_account_change': true,
      });
      expect(s.api.calls[1].body, {'reason': 'IBAN refusé'});
    });

    test('export : fichier CSV seulement', () async {
      final s = _open();
      await PayoutService(s.api).export(agencyOrgId, batchId);
      final call = s.api.calls.single;
      expect(call.path, '$fundsBase/batches/$batchId/export');
      expect(call.body, {'text/csv'});
    });

    test('403 double authentification : message clair', () async {
      final s = _open(OwnerFundsApi(onWrite: (_) => twoFactorRequired()));
      await expectLater(
        PayoutService(s.api)
            .validate(agencyOrgId, _batch(), key: 'cle-valid-02'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('double authentification'),
          ),
        ),
      );
    });
  });

  group('lectures de reporting', () {
    test('vue du mois, calcul du mandant, lot et clôture', () async {
      final s = _open();
      final service = OwnerFundsReportingService(s.api);
      await service.overview(agencyOrgId, '2026-12');
      await service.mandantDetail(agencyOrgId, mandantId, '2026-12');
      await service.batchContext(agencyOrgId, batchId);
      await service.closing(agencyOrgId, '2026-11');
      final base = '/org/$agencyOrgId/reporting/funds';
      expect(s.api.calls.map((c) => c.path), [
        '$base/payouts',
        '$base/payouts/mandants/$mandantId',
        '$base/payouts/batches/$batchId',
        '$base/closing',
      ]);
      expect(s.api.calls.first.query, {'month': '2026-12'});
    });

    test('noms : un nom introuvable est compté, pas inventé', () async {
      final api = FakeApiClient((call) {
        if (call.path.endsWith(otherMandantId)) {
          return problem(404, 'not_found', 'Introuvable');
        }
        return OwnerFundsApi().call(call);
      });
      final book = await OwnerFundsReportingService(api)
          .names(agencyOrgId, [mandantId, otherMandantId, mandantId]);
      expect(book.of(mandantId), 'Claire Martin');
      expect(book.missing, 1);
      expect(book.notice, isNotNull);
    });

    test('compte rendu de gestion : PDF seulement', () async {
      final s = _open();
      await OwnerFundsReportingService(s.api)
          .managementReport(agencyOrgId, reportId);
      expect(s.api.calls.single.body, {'application/pdf'});
    });
  });

  group('retenues et honoraires', () {
    test('retenues actives : filtre envoyé au serveur', () async {
      final s = _open();
      await HoldsFeesService(s.api).holds(agencyOrgId, activeOnly: true);
      expect(s.api.calls.single.query, {'per_page': 100, 'active': 1});
      await HoldsFeesService(s.api).holds(agencyOrgId, activeOnly: false);
      expect(s.api.calls.last.query, {'per_page': 100});
    });

    test('retenue d’un mandant : filtre mandant et actives', () async {
      final s = _open();
      await HoldsFeesService(s.api).holdsOf(agencyOrgId, mandantId);
      expect(s.api.calls.single.query, {
        'per_page': 100,
        'mandant': mandantId,
        'active': 1,
      });
    });

    test('pose d’une réserve : montant entier et motif', () async {
      final s = _open(OwnerFundsApi(onWrite: (_) => {'data': holdJson()}));
      await HoldsFeesService(s.api).place(
        agencyOrgId,
        const HoldCommand(
          mandantId: mandantId,
          kind: HoldKind.reserve,
          amountMinor: 50000,
          reason: HoldReason.worksReserve,
          comment: 'Toiture',
        ),
        key: 'cle-hold-001',
      );
      final call = s.api.calls.single;
      expect(call.path, '$fundsBase/holds');
      expect(call.body, {
        'mandant_party_id': mandantId,
        'kind': 'reserve',
        'amount': 50000,
        'reason': 'works_reserve',
        'comment': 'Toiture',
      });
      expect(call.headers, {'Idempotency-Key': 'cle-hold-001'});
    });

    test('blocage total : aucun montant envoyé', () {
      const command = HoldCommand(
        mandantId: mandantId,
        kind: HoldKind.full,
        amountMinor: 1,
        reason: HoldReason.dispute,
        comment: '',
      );
      expect(command.toBody().containsKey('amount'), isFalse);
      expect(command.toBody().containsKey('comment'), isFalse);
    });

    test('levée : route de la retenue', () async {
      final s = _open(OwnerFundsApi(onWrite: (_) => {'data': holdJson()}));
      await HoldsFeesService(s.api)
          .release(agencyOrgId, holdId, key: 'cle-levee-01');
      expect(s.api.calls.single.path, '$fundsBase/holds/$holdId/release');
    });

    test('honoraires du mois et mandats actifs', () async {
      final s = _open();
      final service = HoldsFeesService(s.api);
      await service.fees(agencyOrgId, month: '2026-11');
      await service.activeMandates(agencyOrgId);
      expect(s.api.calls.first.query, {'per_page': 100, 'month': '2026-11'});
      expect(s.api.calls.last.path, '/org/$agencyOrgId/mandates');
      expect(s.api.calls.last.query, {'status': 'active', 'per_page': 100});
    });

    test(
      'simulation : barème en points de base, sans clé d’écriture',
      () async {
        final s = _open(OwnerFundsApi(onWrite: (_) => simulationJson()));
        final result = await HoldsFeesService(s.api).simulate(
          agencyOrgId,
          const FeeSimulationCommand(
            mandateId: mandateId,
            kind: FeeKind.percentage,
            basisPoints: 800,
            flatMinor: null,
            base: FeeBase.rent,
            minimumMinor: 5000,
            taxMode: FeeTaxMode.exclTax,
            months: 3,
          ),
        );
        expect(s.api.calls.single.path, '$fundsBase/fees/simulations');
        expect(s.api.calls.single.body, {
          'mandate_id': mandateId,
          'fee_kind': 'percentage',
          'fee_basis_points': 800,
          'fee_base': 'rent',
          'fee_minimum_amount': 5000,
          'fee_tax_mode': 'excl_tax',
          'months': 3,
        });
        expect(result.months, hasLength(1));
      },
    );
  });

  group('fonds de tiers et demandes', () {
    test('apport, confirmation, prélèvement : corps et clés', () async {
      final s = _open(
        OwnerFundsApi(
          onWrite: (call) => call.path.endsWith('withdrawals')
              ? {'data': transferJson()}
              : {'data': depositJson()},
        ),
      );
      final service = TrustService(s.api);
      final command = TrustMovementCommand(
        amountMinor: 100000,
        executedOn: DateTime(2026, 12, 15),
        reference: 'APPORT-1215',
      );
      await service.requestDeposit(agencyOrgId, command, key: 'cle-appo-001');
      await service.confirmDeposit(agencyOrgId, depositId, key: 'cle-conf-001');
      await service.withdrawFees(agencyOrgId, command, key: 'cle-retr-001');
      expect(s.api.calls.map((c) => c.path), [
        '$fundsBase/trust/deposits',
        '$fundsBase/trust/deposits/$depositId/confirm',
        '$fundsBase/trust/withdrawals',
      ]);
      expect(s.api.calls.first.body, {
        'amount': 100000,
        'executed_on': '2026-12-15',
        'reference': 'APPORT-1215',
      });
      expect(s.api.calls.map((c) => c.headers!['Idempotency-Key']), [
        'cle-appo-001',
        'cle-conf-001',
        'cle-retr-001',
      ]);
    });

    test('clôture : mois et avertissements du serveur', () async {
      final s = _open(
        OwnerFundsApi(
          onWrite: (_) => {
            'data': periodJson('2026-11'),
            'warnings': ['Un rapprochement date de 12 jours.'],
          },
        ),
      );
      final result = await TrustService(s.api)
          .closeMonth(agencyOrgId, '2026-11', key: 'cle-clot-001');
      expect(
        s.api.calls.single.path,
        '/org/$agencyOrgId/accounting/periods/close',
      );
      expect(s.api.calls.single.body, {'month': '2026-11'});
      expect(result.warnings, ['Un rapprochement date de 12 jours.']);
    });

    test('demandes : statut filtré côté serveur', () async {
      final s = _open();
      await PayoutRequestService(s.api)
          .list(agencyOrgId, RequestStatus.approved);
      expect(s.api.calls.single.query!['status'], 'approved');
    });

    test('approbation et refus : version de la demande jointe', () async {
      final s = _open(OwnerFundsApi(onWrite: (_) => {'data': requestJson()}));
      final request = PayoutAccountRequest.fromJson(requestJson());
      final service = PayoutRequestService(s.api);
      await service.approve(
        agencyOrgId,
        request,
        const ApproveCommand(
          iban: 'FR7630006000011234567890189',
          holderName: 'Claire Martin',
        ),
      );
      await service.reject(agencyOrgId, request, 'Pièce illisible');
      expect(s.api.calls.first.body, {
        'lock_version': 2,
        'iban': 'FR7630006000011234567890189',
        'holder_name': 'Claire Martin',
      });
      expect(s.api.calls.last.body, {
        'lock_version': 2,
        'reason': 'Pièce illisible',
      });
    });

    test('pièce justificative : PDF ou image', () async {
      final s = _open();
      await PayoutRequestService(s.api).proof(agencyOrgId, requestId);
      expect(s.api.calls.single.body, {
        'application/pdf',
        'image/jpeg',
        'image/png',
      });
    });
  });
}
