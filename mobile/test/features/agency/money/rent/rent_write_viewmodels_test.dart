import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/money/rent/models/payment_commands.dart';
import 'package:eguardimmo/features/agency/money/rent/services/rent_read_service.dart';
import 'package:eguardimmo/features/agency/money/rent/services/rent_write_service.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/lease_rent_viewmodel.dart';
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

void main() {
  group('bail', () {
    test('solde, échéances récentes triées et génération rapportée', () async {
      final server = RentApi(
        onWrite: (call) => {
          'data': {'created': 2, 'existing': 1},
        },
      );
      final s = _server(server);
      final viewModel = LeaseRentViewModel(
        s.read,
        s.writes,
        agencyOrgId,
        leaseId,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull?.balance.balance.minor, 35000);
      await viewModel.generate();
      expect(viewModel.generation?.created, 2);
    });

    test(
      'remboursement sans 2FA : 403 du serveur affiché, aucun succès',
      () async {
        final server = RentApi(onWrite: (call) => twoFactorRequired());
        final s = _server(server);
        final viewModel = LeaseRentViewModel(
          s.read,
          s.writes,
          agencyOrgId,
          leaseId,
        );
        await viewModel.load();
        final result = await viewModel.refundAdvance(
          const RefundCommand(leaseId: leaseId, amountMinor: 5000),
        );
        expect(result, isA<WriteRefused>());
        expect((result as WriteRefused).status, 403);
        expect(result.message, contains('double authentification'));
        expect(viewModel.refund, isNull);
      },
    );
  });
}
