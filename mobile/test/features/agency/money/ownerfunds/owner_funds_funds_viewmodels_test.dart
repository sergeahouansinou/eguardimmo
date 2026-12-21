import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/commands.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/owner_funds_enums.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/payout_request.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/viewmodels/fees_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/viewmodels/holds_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/viewmodels/mandant_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/viewmodels/payout_requests_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/viewmodels/trust_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'owner_funds_fixtures.dart';

import 'owner_funds_vm_support.dart';

void main() {
  group('compte du mandant et retenues', () {
    test('compte : évaluation, calcul, retenues actives', () async {
      final s = open(OwnerFundsApi());
      final model = MandantViewModel(
        s.payouts,
        s.reporting,
        s.holds,
        agencyOrgId,
        mandantId,
        clock: () => clock,
      );
      await model.load();
      final data = model.state.dataOrNull!;
      expect(data.name, 'Claire Martin');
      expect(data.evaluation.net.minor, 125000);
      expect(data.holds, hasLength(1));
      expect(
        s.api.calls
            .firstWhere((c) => c.path.endsWith('/mandants/$mandantId'))
            .query,
        {'month': '2026-12'},
      );
    });

    test('pose d’une retenue : écriture puis relecture', () async {
      final server = OwnerFundsApi()..onWrite = (_) => {'data': holdJson()};
      final s = open(server);
      final model = MandantViewModel(
        s.payouts,
        s.reporting,
        s.holds,
        agencyOrgId,
        mandantId,
        clock: () => clock,
      );
      await model.load();
      const command = HoldCommand(
        mandantId: mandantId,
        kind: HoldKind.full,
        amountMinor: null,
        reason: HoldReason.dispute,
        comment: '',
      );
      expect(await model.placeHold(command), isA<WriteDone>());
      expect(posts(s.api).single.path, '$fundsBase/holds');
    });

    test('liste des retenues : filtre actives puis toutes', () async {
      final s = open(OwnerFundsApi());
      final model = HoldsViewModel(
        s.holds,
        s.reporting,
        agencyOrgId,
        clock: () => clock,
      );
      await model.load();
      expect(model.state.dataOrNull!.holds, hasLength(1));
      await model.showActiveOnly(false);
      final queries = [
        for (final c in s.api.calls.where((c) => c.path.endsWith('/holds')))
          c.query!,
      ];
      expect(queries.first['active'], 1);
      expect(queries.last.containsKey('active'), isFalse);
    });

    test('retenue refusée en 422 : erreurs de champ conservées', () async {
      final server = OwnerFundsApi()
        ..onWrite = (_) => problem(
          422,
          'validation',
          'Données invalides.',
          fieldErrors: {
            'amount': ['Le montant est obligatoire pour une réserve.'],
          },
        );
      final s = open(server);
      final model = HoldsViewModel(s.holds, s.reporting, agencyOrgId);
      await model.load();
      final result = await model.place(
        const HoldCommand(
          mandantId: mandantId,
          kind: HoldKind.reserve,
          amountMinor: 1,
          reason: HoldReason.other,
          comment: '',
        ),
      );
      expect((result as WriteRefused).fieldErrors['amount'], isNotEmpty);
    });

    test('levée : retenue mise à jour par le serveur', () async {
      final server = OwnerFundsApi()
        ..onWrite = (_) => {'data': holdJson(released: true)};
      final s = open(server);
      final model = HoldViewModel(
        s.holds,
        agencyOrgId,
        (await s.holds.holds(agencyOrgId, activeOnly: true)).single,
      );
      await model.load();
      expect(await model.release(direct), isA<WriteDone>());
      expect(model.state.dataOrNull!.isActive, isFalse);
    });
  });

  group('honoraires', () {
    test('mois choisi envoyé au serveur', () async {
      final s = open(OwnerFundsApi());
      final model = FeesViewModel(s.holds, s.reporting, agencyOrgId);
      await model.load();
      await model.selectMonth('2026-11');
      final queries = [
        for (final c in s.api.calls.where((c) => c.path.endsWith('/fees')))
          c.query!,
      ];
      expect(queries.last['month'], '2026-11');
      expect(model.state.dataOrNull!.names.of(mandantId), 'Claire Martin');
    });

    test('simulation : résultat du serveur conservé', () async {
      final server = OwnerFundsApi()..onWrite = (_) => simulationJson();
      final s = open(server);
      final model = FeeSimulationViewModel(s.holds, agencyOrgId);
      await model.load();
      expect(model.state.dataOrNull, hasLength(1));
      const command = FeeSimulationCommand(
        mandateId: mandateId,
        kind: FeeKind.flat,
        basisPoints: null,
        flatMinor: 9000,
        base: FeeBase.rentAndCharges,
        minimumMinor: 0,
        taxMode: FeeTaxMode.inclTax,
        months: 1,
      );
      expect(await model.simulate(command), isA<WriteDone>());
      expect(model.result!.months, hasLength(1));
      expect(posts(s.api).single.body, containsPair('fee_flat_amount', 9000));
    });
  });

  group('fonds de tiers et clôture', () {
    test('couverture et apports chargés ensemble', () async {
      final s = open(OwnerFundsApi());
      final model = TrustViewModel(s.trust, agencyOrgId);
      await model.load();
      expect(model.state.dataOrNull!.coverage.covered, isTrue);
      expect(model.state.dataOrNull!.deposits, hasLength(1));
    });

    test('confirmation d’un apport : preuve, clé puis relecture', () async {
      final server = OwnerFundsApi()
        ..onWrite = (_) => {'data': depositJson(status: 'confirmed')};
      final s = open(server);
      final model = TrustViewModel(s.trust, agencyOrgId);
      await model.load();
      final deposit = model.state.dataOrNull!.deposits.single;
      expect(
        await model.confirmDeposit(deposit, declined),
        isA<WriteIgnored>(),
      );
      expect(posts(s.api), isEmpty);
      expect(await model.confirmDeposit(deposit, direct), isA<WriteDone>());
      expect(
        posts(s.api).single.path,
        '$fundsBase/trust/deposits/$depositId/confirm',
      );
    });

    test('prélèvement refusé : message du serveur, pas de relecture', () async {
      final server = OwnerFundsApi()
        ..onWrite = (_) =>
            problem(422, 'fees_exceeded', 'Honoraires dépassés.');
      final s = open(server);
      final model = TrustViewModel(s.trust, agencyOrgId);
      await model.load();
      final result = await model.withdrawFees(
        TrustMovementCommand(
          amountMinor: 999999,
          executedOn: DateTime(2026, 12, 18),
          reference: '',
        ),
        direct,
      );
      expect((result as WriteRefused).message, 'Honoraires dépassés.');
    });

    test(
      'clôture : mois précédent par défaut, avertissements gardés',
      () async {
        final server = OwnerFundsApi()
          ..onWrite = (_) => {
            'data': periodJson('2026-11'),
            'warnings': ['Rapprochement ancien.'],
          };
        final s = open(server);
        final model = ClosingViewModel(
          s.trust,
          s.reporting,
          agencyOrgId,
          clock: () => clock,
        );
        expect(model.month, '2026-11');
        await model.load();
        expect(model.state.dataOrNull!.checklist.canClose, isTrue);
        expect(await model.close(direct), isA<WriteDone>());
        expect(model.warnings, ['Rapprochement ancien.']);
        expect(posts(s.api).single.body, {'month': '2026-11'});
      },
    );

    test(
      'mois sans clôture possible : bouton réservé aux mois terminés',
      () async {
        final server = OwnerFundsApi()
          ..closing = closingJson(blockers: ['trust_funds_gap']);
        final s = open(server);
        final model = ClosingViewModel(
          s.trust,
          s.reporting,
          agencyOrgId,
          clock: () => clock,
        );
        await model.load();
        expect(model.state.dataOrNull!.checklist.canClose, isFalse);
      },
    );
  });

  group('demandes de compte', () {
    test('liste : statut en attente par défaut, noms résolus', () async {
      final s = open(OwnerFundsApi());
      final model = PayoutRequestsViewModel(
        s.requests,
        s.reporting,
        agencyOrgId,
      );
      await model.load();
      expect(model.status, RequestStatus.pending);
      expect(model.state.dataOrNull!.names.of(mandantId), 'Claire Martin');
      await model.selectStatus(RequestStatus.rejected);
      expect(
        s.api.calls
            .where((c) => c.path.endsWith('payout-account-requests'))
            .last
            .query!['status'],
        'rejected',
      );
    });

    test('approbation : IBAN ressaisi envoyé, demande mise à jour', () async {
      final server = OwnerFundsApi()
        ..onWrite = (_) => {'data': requestJson(status: 'approved', lock: 3)};
      final s = open(server);
      final model = PayoutRequestViewModel(
        s.requests,
        agencyOrgId,
        PayoutAccountRequest.fromJson(requestJson()),
      );
      await model.load();
      final result = await model.approve(
        const ApproveCommand(
          iban: 'FR7630006000011234567890189',
          holderName: 'Claire Martin',
        ),
        direct,
      );
      expect(result, isA<WriteDone>());
      expect(model.current.status, RequestStatus.approved);
      expect(posts(s.api).single.body, containsPair('lock_version', 2));
    });

    test('refus 403 d’auto-approbation : message du serveur', () async {
      final server = OwnerFundsApi()
        ..onWrite = (_) => problem(
          403,
          'self_approval',
          'Un autre validateur doit approuver.',
        );
      final s = open(server);
      final model = PayoutRequestViewModel(
        s.requests,
        agencyOrgId,
        PayoutAccountRequest.fromJson(requestJson()),
      );
      await model.load();
      final result = await model.approve(
        const ApproveCommand(
          iban: 'FR7630006000011234567890189',
          holderName: 'Claire Martin',
        ),
        direct,
      );
      expect((result as WriteRefused).message, contains('autre validateur'));
      expect(model.current.status, RequestStatus.pending);
    });

    test('pièce justificative : octets du serveur', () async {
      final s = open(OwnerFundsApi());
      final model = PayoutRequestViewModel(
        s.requests,
        agencyOrgId,
        PayoutAccountRequest.fromJson(requestJson()),
      );
      expect((await model.proof()).bytes, isNotEmpty);
    });
  });
}
