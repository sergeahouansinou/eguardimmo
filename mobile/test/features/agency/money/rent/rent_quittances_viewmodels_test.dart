import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/money/rent/models/installment_query.dart';
import 'package:eguardimmo/features/agency/money/rent/models/payment_commands.dart';
import 'package:eguardimmo/features/agency/money/rent/models/payment_query.dart';
import 'package:eguardimmo/features/agency/money/rent/models/rent_enums.dart';
import 'package:eguardimmo/features/agency/money/rent/services/online_read_service.dart';
import 'package:eguardimmo/features/agency/money/rent/services/rent_read_service.dart';
import 'package:eguardimmo/features/agency/money/rent/services/rent_write_service.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/installment_detail_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/installment_payments_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/installments_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/new_installment_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/new_payment_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/payments_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'rent_fixtures.dart';

({
  FakeApiClient api,
  RentReadService read,
  RentWriteService writes,
  OnlineReadService online,
})
_server(RentApi server) {
  final api = FakeApiClient(server.call);
  return (
    api: api,
    read: RentReadService(api),
    writes: RentWriteService(api),
    online: OnlineReadService(api),
  );
}

List<RecordedCall> _posts(FakeApiClient api) =>
    api.calls.where((c) => c.method == 'POST').toList();

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('quittances (139)', () {
    test(
      'onglet ordinaire : locataire nommé, totaux et statut côté serveur',
      () async {
        final s = _server(RentApi());
        final viewModel = InstallmentsViewModel(s.read, s.writes, agencyOrgId);
        await viewModel.load();
        final row = viewModel.visibleRows.single;
        expect(row.tenant, 'Camille Hernandez');
        final totals = viewModel.totals!;
        expect(totals.billed, 65000);
        expect(totals.collected, 30000);
        expect(totals.unpaid, 35000);
        await viewModel.selectStatus(QuickStatus.late);
        final queries = [
          for (final call in s.api.calls)
            if (call.path.endsWith('/installments')) call.query!,
        ];
        expect(queries.first.containsKey('status'), isFalse);
        expect(queries.last['overdue'], 1);
      },
    );

    test('recherche, type d’échéance et période : filtrés', () async {
      final s = _server(RentApi());
      final viewModel = InstallmentsViewModel(s.read, s.writes, agencyOrgId);
      await viewModel.load();
      viewModel.setQuery('introuvable');
      expect(viewModel.visibleRows, isEmpty);
      viewModel.setQuery('camille');
      expect(viewModel.visibleRows, hasLength(1));
      await viewModel.applyFilters(
        const InstallmentFilters(kind: InstallmentKind.adjustment),
      );
      expect(viewModel.visibleRows, isEmpty);
      expect(viewModel.activeFilters, 1);
      await viewModel.applyFilters(
        InstallmentFilters(
          from: DateTime(2026, 12),
          to: DateTime(2026, 12, 31),
        ),
      );
      final last = s.api.calls.last.query!;
      expect(last['due_from'], '2026-12-01');
      expect(last['due_to'], '2026-12-31');
    });

    test(
      'onglet récurrentes : échéances générées et prochaine échéance',
      () async {
        final s = _server(RentApi());
        final viewModel = InstallmentsViewModel(
          s.read,
          s.writes,
          agencyOrgId,
          clock: () => DateTime(2026, 12, 1),
        );
        await viewModel.selectTab(InstallmentsTab.recurring);
        final series = viewModel.visibleSeries.single;
        expect(series.generated, 1);
        expect(series.next, DateTime(2026, 12, 5));
        expect(series.perPeriod?.minor, 65000);
        expect(series.stopped, isFalse);
        viewModel.selectSeries(SeriesFilter.stopped);
        expect(viewModel.visibleSeries, isEmpty);
      },
    );

    test(
      'émission d’avis : POST puis liste relue ; génération rapportée',
      () async {
        final server = RentApi(
          onWrite: (call) => call.path.endsWith('/generate')
              ? {
                  'data': {'created': 2, 'existing': 1},
                }
              : {'data': installmentJson(status: 'issued')},
        );
        final s = _server(server);
        final viewModel = InstallmentsViewModel(s.read, s.writes, agencyOrgId);
        await viewModel.load();
        expect(await viewModel.issueNotice(installmentId), isA<WriteDone>());
        expect(
          _posts(s.api).single.path,
          '$rentBase/installments/$installmentId/issue',
        );
        expect(_posts(s.api).single.headers!['Idempotency-Key'], isNotEmpty);
        await viewModel.generate(leaseId);
        expect(viewModel.generation?.created, 2);
        expect(
          s.api.calls.where(
            (c) => c.method == 'GET' && c.path.endsWith('/installments'),
          ),
          hasLength(3),
        );
      },
    );

    test(
      'annulation refusée par le serveur : message gardé, aucune réussite',
      () async {
        final server = RentApi(
          onWrite: (call) =>
              problem(409, 'conflict', 'Des paiements sont liés.'),
        );
        final s = _server(server);
        final viewModel = InstallmentsViewModel(s.read, s.writes, agencyOrgId);
        await viewModel.load();
        final result = await viewModel.cancel(installmentId, 'Bail transféré');
        expect(result, isA<WriteRefused>());
        expect((result as WriteRefused).message, 'Des paiements sont liés.');
      },
    );

    test('panne réseau : échec affiché, jamais une liste vide', () async {
      final api = FakeApiClient((call) => networkFailure());
      final viewModel = InstallmentsViewModel(
        RentReadService(api),
        RentWriteService(api),
        agencyOrgId,
      );
      await viewModel.load();
      expect(viewModel.state, isA<Failed<dynamic>>());
    });
  });

  group('paiements (142)', () {
    PaymentsViewModel build(_Server s) =>
        PaymentsViewModel(s.read, s.online, s.writes, agencyOrgId);

    test(
      'encaissements : imputé sur la période, total sans les annulés',
      () async {
        final s = _server(
          RentApi()
            ..payments = [
              paymentJson(),
              paymentJson(status: 'cancelled', withAllocations: false),
            ],
        );
        final viewModel = build(s);
        await viewModel.load();
        final rows = viewModel.visibleManual;
        expect(rows, hasLength(2));
        expect(rows.first.imputation, 'Décembre 2026');
        expect(rows.first.installmentId, installmentId);
        expect(rows.last.imputation, '—');
        expect(viewModel.manualSum?.total.minor, 30000);
      },
    );

    test('filtres : statut au serveur, moyen et locataire en local', () async {
      final s = _server(RentApi());
      final viewModel = build(s);
      await viewModel.load();
      await viewModel.applyFilters(
        const PaymentFilters(method: PaymentMethod.cheque),
      );
      expect(viewModel.visibleManual, isEmpty);
      await viewModel.applyFilters(
        const PaymentFilters(
          method: PaymentMethod.transfer,
          tenant: 'hernandez',
        ),
      );
      expect(viewModel.visibleManual, hasLength(1));
      await viewModel.applyFilters(
        const PaymentFilters(status: PaymentStatusFilter.cancelled),
      );
      final queries = [
        for (final call in s.api.calls)
          if (call.path.endsWith('/payments')) call.query!,
      ];
      expect(queries.last['status'], 'cancelled');
    });

    test(
      'en ligne : lecture de l’aperçu, statut filtré, somme des réussis',
      () async {
        final s = _server(RentApi());
        final viewModel = build(s);
        await viewModel.selectTab(PaymentsTab.online);
        expect(viewModel.visibleOnline, hasLength(1));
        expect(viewModel.onlineSum?.total.minor, 65000);
        viewModel.selectOnline(OnlineFilter.failed);
        expect(viewModel.visibleOnline, isEmpty);
        expect(
          s.api.calls.last.path,
          '/org/$agencyOrgId/online-payments/overview',
        );
      },
    );

    test('annulation : motif envoyé puis liste relue', () async {
      final server = RentApi(
        onWrite: (call) => {'data': paymentJson(status: 'cancelled')},
      );
      final s = _server(server);
      final viewModel = build(s);
      await viewModel.load();
      final payment = viewModel.visibleManual.single.row.payment;
      expect(
        await viewModel.cancel(payment, 'Chèque impayé'),
        isA<WriteDone>(),
      );
      expect(_posts(s.api).single.body, {'reason': 'Chèque impayé'});
    });
  });

  group('nouveau paiement (143)', () {
    test('baux avec reste dû calculé sur les échéances ouvertes', () async {
      final s = _server(RentApi());
      final viewModel = NewPaymentViewModel(s.read, s.writes, agencyOrgId);
      await viewModel.load();
      final choice = viewModel.state.dataOrNull!.choices.single;
      expect(choice.restMinor, 35000);
      expect(choice.hasRest, isTrue);
    });

    test('paiement : corps, clé d’idempotence et paiement gardé', () async {
      final server = RentApi(
        onWrite: (call) => {
          'data': paymentJson(receipts: {installmentId: 'issued'}),
        },
      );
      final s = _server(server);
      final viewModel = NewPaymentViewModel(s.read, s.writes, agencyOrgId);
      await viewModel.load();
      final result = await viewModel.submit(
        const NewPayment(
          leaseId: leaseId,
          amountMinor: 35000,
          method: PaymentMethod.transfer,
          receivedOn: '2026-12-20',
        ),
      );
      expect(result, isA<WriteDone>());
      final post = _posts(s.api).single;
      expect(post.body, containsPair('amount', 35000));
      expect(post.body, containsPair('lease_id', leaseId));
      expect(viewModel.recorded?.receipts[installmentId], ReceiptState.issued);
    });

    test('refus 422 : erreurs de champ remontées', () async {
      final server = RentApi(
        onWrite: (call) => problem(
          422,
          'validation_failed',
          'Les données sont invalides.',
          fieldErrors: {
            'amount': ['Le montant doit être supérieur à zéro.'],
          },
        ),
      );
      final s = _server(server);
      final viewModel = NewPaymentViewModel(s.read, s.writes, agencyOrgId);
      await viewModel.load();
      final result = await viewModel.submit(
        const NewPayment(
          leaseId: leaseId,
          amountMinor: 1,
          method: PaymentMethod.cash,
          receivedOn: '2026-12-20',
        ),
      );
      expect((result as WriteRefused).fieldErrors['amount'], [
        'Le montant doit être supérieur à zéro.',
      ]);
    });
  });

  group('appel de loyer (141)', () {
    test('baux : dernier total et échéances déjà générées', () async {
      final s = _server(RentApi());
      final viewModel = NewInstallmentViewModel(s.read, s.writes, agencyOrgId);
      await viewModel.load();
      final choice = viewModel.state.dataOrNull!.choices.single;
      expect(choice.generated, 1);
      expect(choice.latestTotal?.minor, 65000);
    });

    test(
      'choix du bail : échéancier lu sur le bail (loyer, provision, jour)',
      () async {
        final s = _server(RentApi());
        final viewModel = NewInstallmentViewModel(
          s.read,
          s.writes,
          agencyOrgId,
        );
        await viewModel.load();
        await viewModel.pick(leaseId);
        final terms = viewModel.terms!;
        expect(terms.dueDay, 5);
        expect(terms.rent?.minor, 65000);
        expect(terms.charges?.minor, 8000);
        expect(terms.total?.minor, 73000);
        expect(terms.timingLabel, 'à échoir');
      },
    );

    test(
      'génération avec avis : seules les échéances à venir sont émises',
      () async {
        final server = RentApi(
          onWrite: (call) => call.path.endsWith('/generate')
              ? {
                  'data': {'created': 1, 'existing': 0},
                }
              : {'data': installmentJson(status: 'issued')},
        )..installmentBody = installmentJson(status: 'upcoming');
        final s = _server(server);
        final viewModel = NewInstallmentViewModel(
          s.read,
          s.writes,
          agencyOrgId,
        );
        await viewModel.load();
        await viewModel.pick(leaseId);
        final result = await viewModel.generate(issue: true);
        expect(result, isA<WriteDone>());
        expect(viewModel.outcome?.created, 1);
        expect(viewModel.outcome?.issued, 1);
        final posts = _posts(s.api);
        expect(posts.map((c) => c.path), [
          '$rentBase/leases/$leaseId/installments/generate',
          '$rentBase/installments/$installmentId/issue',
        ]);
        final reads = s.api.calls.where(
          (c) =>
              c.query?['status'] == 'upcoming' && c.query?['lease'] == leaseId,
        );
        expect(reads, hasLength(1));
      },
    );

    test('génération sans avis : aucune émission', () async {
      final server = RentApi(
        onWrite: (call) => {
          'data': {'created': 0, 'existing': 3},
        },
      );
      final s = _server(server);
      final viewModel = NewInstallmentViewModel(s.read, s.writes, agencyOrgId);
      await viewModel.load();
      await viewModel.pick(leaseId);
      await viewModel.generate(issue: false);
      expect(viewModel.outcome?.nothingToDo, isTrue);
      expect(_posts(s.api), hasLength(1));
    });
  });

  group('quittance (140) et paiements d’une quittance (144)', () {
    test('fiche : bail, solde, paiements imputés', () async {
      final s = _server(RentApi());
      final viewModel = InstallmentDetailViewModel(
        s.read,
        s.writes,
        agencyOrgId,
        installmentId,
      );
      await viewModel.load();
      final detail = viewModel.state.dataOrNull!;
      expect(detail.balance.balance.minor, 35000);
      expect(detail.payments.single.id, paymentId);
      expect(detail.lease?.reference, 'BL-2026-71891');
    });

    test('enregistrement et annulation de paiement depuis la fiche', () async {
      final server = RentApi(onWrite: (call) => {'data': paymentJson()});
      final s = _server(server);
      final viewModel = InstallmentDetailViewModel(
        s.read,
        s.writes,
        agencyOrgId,
        installmentId,
      );
      await viewModel.load();
      final done = await viewModel.recordPayment(
        const NewPayment(
          leaseId: leaseId,
          amountMinor: 35000,
          method: PaymentMethod.cash,
          receivedOn: '2026-12-20',
        ),
      );
      expect(done, isA<WriteDone>());
      expect(viewModel.recorded?.id, paymentId);
      await viewModel.cancelPayment(paymentId, 'Erreur de saisie');
      final posts = _posts(s.api);
      expect(posts.first.path, '$rentBase/payments');
      expect(posts.last.path, '$rentBase/payments/$paymentId/cancel');
      expect(posts.last.body, {'reason': 'Erreur de saisie'});
    });

    test(
      'paiements d’une quittance : pourcentage payé et filtre de moyen',
      () async {
        final s = _server(RentApi());
        final viewModel = InstallmentPaymentsViewModel(
          s.read,
          s.writes,
          agencyOrgId,
          installmentId,
        );
        await viewModel.load();
        final data = viewModel.state.dataOrNull!;
        expect(data.percent, 46);
        expect(data.tenant, 'Camille Hernandez');
        expect(viewModel.visible, hasLength(1));
        viewModel.applyFilters(
          const PaymentFilters(method: PaymentMethod.cash),
        );
        expect(viewModel.visible, isEmpty);
        expect(viewModel.filters.active, 1);
      },
    );

    test(
      'annulation d’un paiement : une seule requête malgré le double appui',
      () async {
        final server = RentApi(
          onWrite: (call) => {'data': paymentJson(status: 'cancelled')},
        );
        final s = _server(server);
        final viewModel = InstallmentPaymentsViewModel(
          s.read,
          s.writes,
          agencyOrgId,
          installmentId,
        );
        await viewModel.load();
        final first = viewModel.cancel(paymentId, 'Erreur');
        final second = await viewModel.cancel(paymentId, 'Erreur');
        expect(second, isA<WriteIgnored>());
        expect(await first, isA<WriteDone>());
        expect(_posts(s.api), hasLength(1));
      },
    );
  });
}

typedef _Server = ({
  FakeApiClient api,
  RentReadService read,
  RentWriteService writes,
  OnlineReadService online,
});
