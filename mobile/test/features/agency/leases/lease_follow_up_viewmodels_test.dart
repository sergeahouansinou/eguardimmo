import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_enums.dart';
import 'package:eguardimmo/features/agency/leases/services/lease_follow_up_service.dart';
import 'package:eguardimmo/features/agency/leases/viewmodels/lease_follow_up_viewmodels.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import 'support/leases_api.dart';

typedef _Setup = ({FakeApiClient client, LeasesApi server});

_Setup _setup() {
  final server = LeasesApi();
  return (client: FakeApiClient(server.call), server: server);
}

Map<String, Object?> _body(RecordedCall call) =>
    call.body! as Map<String, Object?>;

void main() {
  group('suivi du bail', () {
    test('seules les demandes de congé du bail sont gardées', () async {
      final setup = _setup();
      final viewModel = LeaseFollowUpViewModel(
        LeaseFollowUpService(setup.client),
        agencyOrgId,
        leaseId,
      );
      await viewModel.load();
      final data = viewModel.state.dataOrNull!;
      expect(data.notices.map((n) => n.id), [noticeRequestId]);
      expect(data.insurance.coverage, CoverageState.expiring);
    });

    test('accuser réception envoie la date puis relit le suivi', () async {
      final setup = _setup();
      final viewModel = LeaseFollowUpViewModel(
        LeaseFollowUpService(setup.client),
        agencyOrgId,
        leaseId,
      );
      await viewModel.load();
      final result = await viewModel.acknowledge(
        noticeRequestId,
        DateTime(2026, 11, 12),
      );
      expect(result, isA<WriteDone>());
      expect(
        setup.server.writes.single.path,
        '${setup.server.base}/notice-requests/$noticeRequestId/acknowledge',
      );
      expect(_body(setup.server.writes.single), {'received_on': '2026-11-12'});
    });

    test('refuser une attestation envoie le motif', () async {
      final setup = _setup();
      final viewModel = LeaseFollowUpViewModel(
        LeaseFollowUpService(setup.client),
        agencyOrgId,
        leaseId,
      );
      await viewModel.load();
      await viewModel.reject(
        submissionId,
        reason: InsuranceRejection.expired,
        note: 'Échue en mai',
      );
      expect(_body(setup.server.writes.single), {
        'reason': 'expired',
        'note': 'Échue en mai',
      });
    });

    test(
      'les pièces retirées disparaissent, retirer une pièce supprime',
      () async {
        final setup = _setup();
        final viewModel = LeaseDocumentsViewModel(
          LeaseFollowUpService(setup.client),
          agencyOrgId,
          leaseId,
        );
        await viewModel.load();
        final documents = viewModel.state.dataOrNull!;
        expect(documents, hasLength(1));
        await viewModel.revoke(documents.single);
        expect(setup.server.writes.single.method, 'DELETE');
        expect(viewModel.state, isA<Loaded<Object?>>());
      },
    );
  });
}
