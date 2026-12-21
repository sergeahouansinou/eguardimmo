import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/models/portfolio.dart';
import 'package:eguardimmo/features/agency/reports/models/attestation.dart';
import 'package:eguardimmo/features/agency/reports/services/attestations_service.dart';
import 'package:eguardimmo/features/agency/reports/viewmodels/attestations_viewmodel.dart';
import 'package:eguardimmo/features/agency/reports/viewmodels/lease_search_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'reports_harness.dart';

({ReportsApi server, FakeApiClient api, AttestationsViewModel viewModel})
_build({String? lease = leaseId}) {
  final server = ReportsApi();
  final api = FakeApiClient(server.call);
  return (
    server: server,
    api: api,
    viewModel: AttestationsViewModel(
      AttestationsService(api),
      orgId,
      () => today,
      initialLeaseId: lease,
    ),
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  test(
    'bail prérempli : relu par le serveur, période du mois dernier',
    () async {
      final t = _build();
      await t.viewModel.load();
      expect(t.viewModel.lease!.id, leaseId);
      expect(t.viewModel.start, DateTime(2026, 11));
      expect(t.viewModel.end, DateTime(2026, 11, 30));
      expect(t.viewModel.formError, isNull);
      expect(
        t.api.calls.any(
          (c) => c.path.endsWith('/reporting/leases/$leaseId/attestations'),
        ),
        isTrue,
      );
    },
  );

  test('bail introuvable : état Failed, aucune liste trompeuse', () async {
    final t = _build(lease: '01a1ef81-0000-7000-8000-000000000000');
    await t.viewModel.load();
    expect(t.viewModel.state, isA<Failed<Object?>>());
  });

  test('sans bail : liste de toute l’agence et formulaire refusé', () async {
    final t = _build(lease: null);
    await t.viewModel.load();
    expect(t.viewModel.formError, 'Choisissez un bail.');
    expect(t.viewModel.canSubmit, isFalse);
    expect(await t.viewModel.issue(), isA<WriteIgnored>());
    expect(t.api.calls.where((c) => c.method == 'POST'), isEmpty);
    expect(t.viewModel.state.dataOrNull, hasLength(2));
  });

  test('émission : clé d’idempotence, corps du loyer et liste relue', () async {
    final t = _build();
    await t.viewModel.load();
    final result = await t.viewModel.issue();
    expect(result, isA<WriteDone>());
    final post = t.api.calls.singleWhere((c) => c.method == 'POST');
    expect(post.path, '/org/$orgId/reporting/leases/$leaseId/attestations');
    expect(post.headers!['Idempotency-Key'], isNotEmpty);
    expect(post.body, {
      'type': 'rent',
      'period_start': '2026-11-01',
      'period_end': '2026-11-30',
    });
    expect(t.viewModel.issued!.number, 'ATT-000001');
  });

  test('domicile : sans date, le serveur prend aujourd’hui', () async {
    final t = _build();
    await t.viewModel.load();
    t.viewModel.selectType(AttestationType.residence);
    await t.viewModel.issue();
    final post = t.api.calls.singleWhere((c) => c.method == 'POST');
    expect(post.body, {'type': 'residence'});
    expect(t.viewModel.issued!.type, AttestationType.residence);
  });

  test(
    'période avant le début du bail ou dans le futur : refusée localement',
    () async {
      final t = _build();
      await t.viewModel.load();
      t.viewModel.setPeriod(DateTime(2025, 12), DateTime(2026, 2));
      expect(t.viewModel.formError, contains('avant le début du bail'));
      t.viewModel.setPeriod(DateTime(2026, 11), DateTime(2027));
      expect(t.viewModel.formError, contains('futur'));
      t.viewModel.setPeriod(DateTime(2026, 3), DateTime(2026, 2));
      expect(t.viewModel.formError, contains('doit suivre'));
      t.viewModel.setPeriod(null, null);
      expect(t.viewModel.formError, contains('Indiquez'));
      expect(t.viewModel.canSubmit, isFalse);
    },
  );

  test('422 aucun loyer payé : refus avec le message du serveur', () async {
    final t = _build();
    await t.viewModel.load();
    t.server.overrides['POST /reporting/leases/$leaseId/attestations'] =
        apiProblem(
          'agency/reports/problem_attestation_nothing_paid',
          status: 422,
        );
    final result = await t.viewModel.issue() as WriteRefused;
    expect(result.status, 422);
    expect(result.message, contains('Aucun encaissement'));
    expect(t.viewModel.issued, isNull);
  });

  test('422 par champ : erreurs de validation conservées', () async {
    final t = _build();
    await t.viewModel.load();
    t.server.overrides['POST /reporting/leases/$leaseId/attestations'] =
        apiProblem(
          'agency/reports/problem_attestation_validation',
          status: 422,
        );
    final result = await t.viewModel.issue() as WriteRefused;
    expect(result.fieldErrors.keys, contains('period_start'));
  });

  test('403 : refus, rien d’émis', () async {
    final t = _build();
    await t.viewModel.load();
    t.server.overrides['POST /reporting/leases/$leaseId/attestations'] =
        forbidden();
    final result = await t.viewModel.issue() as WriteRefused;
    expect(result.status, 403);
  });

  test('changer de bail : attestation émise oubliée', () async {
    final t = _build();
    await t.viewModel.load();
    await t.viewModel.issue();
    await t.viewModel.selectLease(
      AgencyLease(
        id: leaseId,
        reference: 'BL-2',
        phase: AgencyLeasePhase.running,
        startsOn: DateTime(2026),
        tenantNames: const [],
      ),
    );
    expect(t.viewModel.issued, isNull);
  });

  group('recherche de bail', () {
    test('requête envoyée en q, liste partielle signalée', () async {
      final server = ReportsApi();
      final api = FakeApiClient(server.call);
      final viewModel = LeaseSearchViewModel(AttestationsService(api), orgId);
      await viewModel.search('Gillet');
      final call = api.calls.single;
      expect(call.query?['q'], 'Gillet');
      expect(call.query?['per_page'], 25);
      expect(viewModel.state.dataOrNull!.items, hasLength(2));
      expect(viewModel.state.dataOrNull!.hasMore, isFalse);
    });

    test('recherche vide : aucun filtre q', () async {
      final api = FakeApiClient(ReportsApi().call);
      final viewModel = LeaseSearchViewModel(AttestationsService(api), orgId);
      await viewModel.search('  ');
      expect(api.calls.single.query?.containsKey('q'), isFalse);
    });
  });
}
