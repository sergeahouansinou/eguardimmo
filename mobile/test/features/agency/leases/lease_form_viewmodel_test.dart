import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_draft.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_enums.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_regime.dart';
import 'package:eguardimmo/features/agency/leases/services/leases_service.dart';
import 'package:eguardimmo/features/agency/leases/viewmodels/lease_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/shared/lookup_models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'support/leases_api.dart';

const _unit = UnitOption(
  id: unitId,
  reference: 'A12',
  propertyId: '01a1ef81-c400-7000-8000-0000000000d1',
  propertyName: 'Résidence Les Tilleuls',
);
const _tenant = PartyOption(
  id: '01a1ef81-c500-7000-8000-0000000000e1',
  name: 'Awa Diallo',
  kind: 'person',
);

({FakeApiClient client, LeasesApi server}) _setup() {
  final server = LeasesApi();
  return (client: FakeApiClient(server.call), server: server);
}

LeaseFormViewModel _form(
  FakeApiClient client, {
  String? leaseId,
  UnitOption? unit,
}) => LeaseFormViewModel(
  LeasesService(client),
  agencyOrgId,
  leaseId: leaseId,
  initialUnit: unit,
);

TermOption _term(int index) => TermOption.fromJson(
  ((apiObject('agency/leases/lease_components'))['data']!
          as List<Object?>)[index]!
      as Map<String, Object?>,
);

void _fill(LeaseFormViewModel form) {
  form.update((draft) {
    draft.parties = [DraftParty(party: _tenant, role: PartyRole.tenant)];
    draft.terms = [DraftTerm(term: _term(0), amountText: '850')];
    draft.startsOn = DateTime(2026, 12);
  });
}

void main() {
  test(
    'un lot de départ charge ses régimes et choisit celui du pays',
    () async {
      final (:client, server: _) = _setup();
      final form = _form(client, unit: _unit);
      await form.load();
      expect(form.regimes, hasLength(2));
      expect(form.draft.mainUnit?.unit.id, unitId);
      expect(form.draft.regime, isNull);
      expect(
        client.calls.map((c) => c.path),
        contains('/org/$agencyOrgId/leases/regimes'),
      );
      expect(
        client.calls.firstWhere((c) => c.path.endsWith('/regimes')).query,
        {'unit': unitId},
      );
    },
  );

  test('choisir un régime applique ses durées par défaut', () async {
    final (:client, server: _) = _setup();
    final form = _form(client, unit: _unit);
    await form.load();
    form.chooseRegime(form.regimes.last);
    expect(form.draft.durationText, '12');
    expect(form.draft.regime?.key, 'fr.residential.furnished');
  });

  test('pays sans régime : message dédié et poursuite impossible', () async {
    final (:client, :server) = _setup();
    server.script['GET /leases/regimes'] = [
      LeasesApi.refusal('problem_jurisdiction', status: 422),
    ];
    final form = _form(client, unit: _unit);
    await form.load();
    expect(form.jurisdictionUnsupported, isTrue);
    expect(form.canContinue, isFalse);
    expect(form.regimes, isEmpty);
  });

  test('l’étape ne passe pas tant que la saisie est invalide', () async {
    final (:client, server: _) = _setup();
    final form = _form(client, unit: _unit);
    await form.load();
    expect(form.next(), isFalse);
    expect(form.errorOf('regime_key'), isNotNull);
    expect(form.step, 0);
    form.chooseRegime(form.regimes.first);
    expect(form.next(), isTrue);
    expect(form.step, 1);
    form.back();
    expect(form.step, 0);
  });

  test(
    'la création envoie le corps complet et mémorise l’identifiant',
    () async {
      final (:client, :server) = _setup();
      final form = _form(client, unit: _unit);
      await form.load();
      form.chooseRegime(form.regimes.first);
      _fill(form);
      final result = await form.submit();
      expect(result, isA<WriteDone>());
      expect(form.createdId, createdLeaseId);
      final call = server.writes.single;
      expect(call.path, '/org/$agencyOrgId/leases');
      final body = call.body! as Map<String, Object?>;
      expect(body['regime_key'], 'fr.residential.unfurnished');
      expect(body['starts_on'], '2026-12-01');
      expect(body['units'], [
        {'unit_id': unitId, 'is_main': true},
      ]);
      expect((body['terms']! as List<Object?>).single, {
        'component_term_id': _term(0).id,
        'amount': 85000,
        'vat_bp': 0,
        'indexed': false,
      });
      expect(body.containsKey('lock_version'), isFalse);
    },
  );

  test(
    'un 422 du serveur place l’erreur sous le champ et saute à son étape',
    () async {
      final (:client, :server) = _setup();
      server.script['POST /leases'] = [
        LeasesApi.refusal('problem_validation', status: 422),
      ];
      final form = _form(client, unit: _unit);
      await form.load();
      form.chooseRegime(form.regimes.first);
      _fill(form);
      final result = await form.submit();
      expect(result, isA<WriteRefused>());
      expect(form.errorOf('starts_on'), 'La date de début est invalide.');
      expect(form.errorOf('terms.0.amount'), 'Le montant doit être positif.');
      expect(form.step, 1);
      expect(form.submitError, isNotNull);
    },
  );

  test('un double appui sur « Créer » n’envoie qu’un bail', () async {
    final (:client, :server) = _setup();
    final form = _form(client, unit: _unit);
    await form.load();
    form.chooseRegime(form.regimes.first);
    _fill(form);
    final first = form.submit();
    final second = form.submit();
    expect(await second, isA<WriteIgnored>());
    expect(await first, isA<WriteDone>());
    expect(server.writes, hasLength(1));
  });

  test('un échec incertain de création invite à relire la liste', () async {
    final (:client, :server) = _setup();
    server.script['POST /leases'] = [networkFailure()];
    final form = _form(client, unit: _unit);
    await form.load();
    form.chooseRegime(form.regimes.first);
    _fill(form);
    final result = await form.submit();
    expect((result as WriteRefused).message, contains('liste'));
  });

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
