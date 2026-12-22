import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_enums.dart';
import 'package:eguardimmo/features/agency/leases/services/leases_service.dart';
import 'package:eguardimmo/features/agency/leases/viewmodels/lease_form_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import 'support/leases_api.dart';

({FakeApiClient client, LeasesApi server}) _setup() {
  final server = LeasesApi();
  return (client: FakeApiClient(server.call), server: server);
}

LeaseFormViewModel _form(FakeApiClient client, {required String leaseId}) =>
    LeaseFormViewModel(LeasesService(client), agencyOrgId, leaseId: leaseId);

void main() {
  test('modifier un brouillon charge le bail et envoie les listes avec lock_version', () async {
    final (:client, :server) = _setup();
    final form = _form(client, leaseId: draftLeaseId);
    await form.load();
    expect(form.isEdit, isTrue);
    expect(form.draft.signed, isFalse);
    expect(form.draft.regime?.key, 'fr.residential.unfurnished');
    form.update((draft) => draft.note = 'Nouvelle note');
    final result = await form.submit();
    expect(result, isA<WriteDone>());
    final call = server.writes.single;
    expect(call.method, 'PATCH');
    final body = call.body! as Map<String, Object?>;
    expect(body['lock_version'], 1);
    expect(body['note'], 'Nouvelle note');
    expect(body['terms'], hasLength(2));
  });

  test(
    'un bail signé n’envoie que note, paiement et champs personnalisés',
    () async {
      final (:client, :server) = _setup();
      final form = _form(client, leaseId: leaseId);
      await form.load();
      expect(form.draft.signed, isTrue);
      expect(form.isLastStep, isTrue);
      form.update((draft) => draft.paymentMethod = PaymentMethod.cheque);
      await form.submit();
      final body = server.writes.single.body! as Map<String, Object?>;
      expect(body.keys, {
        'lock_version',
        'note',
        'payment_method',
        'custom_fields',
      });
      expect(body['payment_method'], 'cheque');
    },
  );

  test('un 409 de version périmée relit la lock_version du bail', () async {
    final (:client, :server) = _setup();
    final form = _form(client, leaseId: leaseId);
    await form.load();
    server.script['PATCH /leases/$leaseId'] = [
      LeasesApi.refusal('problem_stale', status: 409),
    ];
    server.lease = 'agency/leases/lease_notice';
    final result = await form.submit();
    expect((result as WriteRefused).status, 409);
    expect(form.draft.lockVersion, 4);
  });
}
