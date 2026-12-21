import 'dart:async';

import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/money/rent/services/rent_read_service.dart';
import 'package:eguardimmo/features/agency/money/rent/services/rent_write_service.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/installment_detail_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/installments_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/payment_detail_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/payments_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/rent_overview_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'rent_fixtures.dart';

({FakeApiClient api, RentReadService read, RentWriteService writes}) _server(
  RentApi server,
) {
  final api = FakeApiClient(server.call);
  return (api: api, read: RentReadService(api), writes: RentWriteService(api));
}

List<RecordedCall> _posts(FakeApiClient api) =>
    api.calls.where((c) => c.method == 'POST').toList();

void main() {
  group('loyers du mois', () {
    test(
      'charge le mois courant puis change de mois et d’onglet côté serveur',
      () async {
        final s = _server(RentApi());
        final viewModel = RentOverviewViewModel(
          s.read,
          agencyOrgId,
          clock: () => DateTime(2026, 12, 21),
        );
        await viewModel.load();
        expect(viewModel.state.dataOrNull?.rows, hasLength(1));
        await viewModel.shiftMonth(-1);
        await viewModel.selectTab(1);
        final queries = [for (final call in s.api.calls) call.query!];
        expect(queries.map((q) => q['month']), [
          '2026-12',
          '2026-11',
          '2026-11',
        ]);
        expect(queries.last['tab'], 'unpaid');
      },
    );

    test('mois vide : état chargé sans ligne, pas d’échec', () async {
      final server = RentApi()..overviewBody = overviewJson(rows: []);
      final viewModel = RentOverviewViewModel(
        _server(server).read,
        agencyOrgId,
      );
      await viewModel.load();
      expect(viewModel.state, isA<Loaded<dynamic>>());
      expect(viewModel.state.dataOrNull?.rows, isEmpty);
    });

    test('panne réseau : échec affiché, jamais un mois vide', () async {
      final viewModel = RentOverviewViewModel(
        _server(RentApi()).read,
        agencyOrgId,
      );
      final api = FakeApiClient((call) => networkFailure());
      final failing = RentOverviewViewModel(RentReadService(api), agencyOrgId);
      await failing.load();
      expect(failing.state, isA<Failed<dynamic>>());
      viewModel.dispose();
    });
  });

  group('échéances', () {
    test('nomme les locataires par l’annuaire des baux', () async {
      final s = _server(RentApi());
      final viewModel = InstallmentsViewModel(s.read, s.writes, agencyOrgId);
      await viewModel.load();
      final row = viewModel.state.dataOrNull!.items.single;
      expect(row.tenant, 'Camille Hernandez');
      expect(row.unit, 'Résidence Le Roux · LOT-49335');
    });

    test('annuaire indisponible : liste affichée et panne signalée', () async {
      final server = RentApi();
      final api = FakeApiClient((call) {
        if (call.path.endsWith('/leases')) return networkFailure();
        return server.call(call);
      });
      final viewModel = InstallmentsViewModel(
        RentReadService(api),
        RentWriteService(api),
        agencyOrgId,
      );
      await viewModel.load();
      final data = viewModel.state.dataOrNull!;
      expect(data.items, hasLength(1));
      expect(data.directoryFailed, isTrue);
      expect(data.items.single.tenant, 'Locataire');
    });

    test('filtre de statut et période : relus côté serveur', () async {
      final s = _server(RentApi());
      final viewModel = InstallmentsViewModel(s.read, s.writes, agencyOrgId);
      await viewModel.load();
      await viewModel.select(InstallmentFilter.late);
      await viewModel.setPeriod(DateTime(2026, 12), DateTime(2026, 12, 31));
      final queries = [
        for (final call in s.api.calls)
          if (call.path.endsWith('/installments')) call.query!,
      ];
      expect(queries.last['overdue'], 1);
      expect(queries.last['due_from'], '2026-12-01');
      expect(viewModel.hasPeriod, isTrue);
    });

    test('émission des avis échus : bilan gardé, liste rechargée', () async {
      final server = RentApi(
        onWrite: (call) => {
          'data': {'issued': 2, 'failed': <Object?>[], 'remaining': false},
        },
      );
      final s = _server(server);
      final viewModel = InstallmentsViewModel(s.read, s.writes, agencyOrgId);
      await viewModel.load();
      final result = await viewModel.issueDueNotices();
      expect(result, isA<WriteDone>());
      expect(viewModel.report?.issued, 2);
      expect(_posts(s.api).single.headers!['Idempotency-Key'], isNotEmpty);
      expect(
        s.api.calls.where((c) => c.path.endsWith('/installments')),
        hasLength(2),
      );
    });
  });

  group('fiche échéance', () {
    test('rassemble bail, paiements imputés et lignes', () async {
      final s = _server(RentApi());
      final viewModel = InstallmentDetailViewModel(
        s.read,
        s.writes,
        agencyOrgId,
        installmentId,
      );
      await viewModel.load();
      final detail = viewModel.state.dataOrNull!;
      expect(detail.lease?.tenantLabel, 'Camille Hernandez');
      expect(detail.payments.single.id, paymentId);
      expect(detail.installment.lines, hasLength(1));
    });

    test('annulation : motif envoyé puis fiche relue', () async {
      final server = RentApi(
        onWrite: (call) => {'data': installmentJson(status: 'cancelled')},
      );
      final s = _server(server);
      final viewModel = InstallmentDetailViewModel(
        s.read,
        s.writes,
        agencyOrgId,
        installmentId,
      );
      await viewModel.load();
      final before = s.api.calls.length;
      final result = await viewModel.cancel('Bail résilié');
      expect(result, isA<WriteDone>());
      expect(_posts(s.api).single.body, {'reason': 'Bail résilié'});
      expect(s.api.calls.length, greaterThan(before + 1));
    });

    test('refus 409 du serveur : message affiché, état conservé', () async {
      final server = RentApi(
        onWrite: (call) => problem(
          409,
          'rent_installment_has_payments',
          'Cette échéance a reçu des encaissements : annulez-les avant d’annuler l’échéance.',
        ),
      );
      final s = _server(server);
      final viewModel = InstallmentDetailViewModel(
        s.read,
        s.writes,
        agencyOrgId,
        installmentId,
      );
      await viewModel.load();
      final result = await viewModel.cancel('Bail résilié');
      expect(result, isA<WriteRefused>());
      expect((result as WriteRefused).message, contains('annulez-les'));
      expect(result.status, 409);
      expect(viewModel.state.dataOrNull?.installment.id, installmentId);
    });

    test('émission de la quittance : quittance gardée', () async {
      final server = RentApi(onWrite: (call) => {'data': receiptJson()});
      final s = _server(server);
      final viewModel = InstallmentDetailViewModel(
        s.read,
        s.writes,
        agencyOrgId,
        installmentId,
      );
      await viewModel.load();
      await viewModel.issueReceipt();
      expect(viewModel.issuedReceipt?.number, 'QT-2026-0001');
      expect(
        _posts(s.api).single.path,
        '$rentBase/installments/$installmentId/receipt',
      );
    });
  });

  group('paiements', () {
    test('liste avec locataire, filtre de statut envoyé au serveur', () async {
      final s = _server(RentApi());
      final viewModel = PaymentsViewModel(s.read, agencyOrgId);
      await viewModel.load();
      await viewModel.select(PaymentFilter.cancelled);
      final queries = [
        for (final call in s.api.calls)
          if (call.path.endsWith('/payments')) call.query!,
      ];
      expect(queries.first.containsKey('status'), isFalse);
      expect(queries.last['status'], 'cancelled');
      expect(
        viewModel.state.dataOrNull!.items.single.tenant,
        'Camille Hernandez',
      );
    });

    test('fiche : imputations détaillées par échéance', () async {
      final s = _server(RentApi());
      final viewModel = PaymentDetailViewModel(
        s.read,
        s.writes,
        agencyOrgId,
        paymentId,
      );
      await viewModel.load();
      final detail = viewModel.state.dataOrNull!;
      expect(detail.installments.keys, [installmentId]);
      expect(detail.lease?.reference, 'BL-2026-71891');
    });

    test(
      'annulation : une seule requête malgré la double soumission',
      () async {
        final gate = Completer<Object?>();
        final server = RentApi();
        final api = FakeApiClient((call) {
          if (call.method == 'POST') return gate.future;
          return server.call(call);
        });
        final viewModel = PaymentDetailViewModel(
          RentReadService(api),
          RentWriteService(api),
          agencyOrgId,
          paymentId,
        );
        await viewModel.load();
        final first = viewModel.cancel('Erreur de saisie');
        final second = await viewModel.cancel('Erreur de saisie');
        expect(second, isA<WriteIgnored>());
        gate.complete({'data': paymentJson(status: 'cancelled')});
        expect(await first, isA<WriteDone>());
        expect(_posts(api), hasLength(1));
      },
    );
  });
}
