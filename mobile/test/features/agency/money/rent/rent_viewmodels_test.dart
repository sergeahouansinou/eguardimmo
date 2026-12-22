import 'dart:async';

import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/money/rent/services/rent_read_service.dart';
import 'package:eguardimmo/features/agency/money/rent/services/rent_write_service.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/payment_detail_viewmodel.dart';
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

  group('fiche paiement', () {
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
