import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/maintenance/models/intervention_list.dart';
import 'package:eguardimmo/features/agency/maintenance/services/agency_interventions_service.dart';
import 'package:eguardimmo/features/agency/maintenance/services/maintenance_catalog_service.dart';
import 'package:eguardimmo/features/agency/maintenance/viewmodels/interventions_list_viewmodel.dart';
import 'package:eguardimmo/features/agency/maintenance/viewmodels/quotes_viewmodel.dart';
import 'package:eguardimmo/features/agency/maintenance/viewmodels/unit_search_viewmodel.dart';
import 'package:eguardimmo/features/agency/models/agency_intervention.dart';
import 'package:eguardimmo/features/agency/models/intervention_parts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';

Object? _server(RecordedCall call) {
  final prefix = '/org/$agencyOrgId';
  if (!call.path.startsWith(prefix)) return null;
  final rest = call.path.substring(prefix.length);
  if (call.method == 'POST' && rest.endsWith('/submit')) {
    return apiFixture('agency/maintenance/submission');
  }
  if (call.method != 'GET') return null;
  if (rest.endsWith('/submission')) {
    return apiFixture('agency/maintenance/submission');
  }
  return switch (rest) {
    '/interventions' => apiFixture('agency/interventions'),
    '/quotes' => apiFixture('agency/maintenance/quotes'),
    '/suppliers' => apiFixture('agency/maintenance/suppliers_active'),
    '/units' => apiFixture('agency/maintenance/units'),
    _ => null,
  };
}

void main() {
  group('liste des interventions', () {
    late FakeApiClient api;
    late AgencyInterventionsViewModel model;

    setUp(() {
      api = FakeApiClient(_server);
      model = AgencyInterventionsViewModel(
        AgencyInterventionsService(api),
        agencyOrgId,
      );
    });

    test(
      'onglet ouvert par défaut, compteurs et indicateurs du serveur',
      () async {
        await model.load();
        expect(api.calls.single.query?['tab'], 'open');
        final page = model.state.dataOrNull!;
        expect(page.items, hasLength(4));
        expect(page.tabs.of(InterventionTab.open), 1);
        expect(page.tabs.of(InterventionTab.archived), 2);
        expect(page.kpis.completedLastMonth, 1);
        expect(page.kpis.averageDays, 6);
        expect(page.kpis.firstQuoteToSubmit, isNull);
      },
    );

    test(
      'onglet et statut transmis au serveur, jamais filtrés en local',
      () async {
        await model.load();
        await model.select(InterventionTab.done);
        expect(api.calls.last.query?['tab'], 'done');
        await model.selectStatus(InterventionStatus.invoiced);
        expect(api.calls.last.query?['status'], 'invoiced');
        expect(model.state.dataOrNull!.items, hasLength(4));
        await model.select(InterventionTab.archived);
        expect(model.status, isNull);
        expect(api.calls.last.query?.containsKey('status'), isFalse);
      },
    );

    test(
      'demandes entrantes : origine locataire et statut signalé fixés',
      () async {
        final incoming = AgencyInterventionsViewModel(
          AgencyInterventionsService(api),
          agencyOrgId,
          origin: 'tenant',
          fixedStatus: InterventionStatus.reported,
        );
        await incoming.load();
        expect(api.calls.last.query?['origin'], 'tenant');
        expect(api.calls.last.query?['status'], 'reported');
      },
    );

    test('statuts proposés cohérents avec les onglets du serveur', () {
      expect(AgencyInterventionsViewModel.statusesOf(InterventionTab.done), [
        InterventionStatus.completed,
        InterventionStatus.invoiced,
        InterventionStatus.closed,
      ]);
      expect(
        AgencyInterventionsViewModel.statusesOf(InterventionTab.archived),
        [InterventionStatus.declined, InterventionStatus.cancelled],
      );
    });

    test(
      'meta sans onglets : échec visible, pas de liste vide trompeuse',
      () async {
        final broken = FakeApiClient(
          (_) => {
            'data': <Object?>[],
            'meta': {'next_cursor': null},
          },
        );
        final viewModel = AgencyInterventionsViewModel(
          AgencyInterventionsService(broken),
          agencyOrgId,
        );
        await viewModel.load();
        expect(viewModel.state, isA<Failed<Object?>>());
      },
    );
  });

  group('recherche de lots', () {
    test(
      'requête sous 2 caractères ignorée, page suivante par curseur',
      () async {
        final api = FakeApiClient((call) {
          final page = apiObject('agency/maintenance/units');
          if (call.query?['cursor'] == null) {
            (page['meta']! as Map<String, Object?>)['next_cursor'] = 'suite';
          }
          return page;
        });
        final model = UnitSearchViewModel(
          MaintenanceCatalogService(api),
          agencyOrgId,
        );
        await model.search('a');
        expect(api.calls.last.query?.containsKey('q'), isFalse);
        expect(model.searchTooShort, isTrue);
        expect(model.hasMore, isTrue);
        await model.loadMore();
        expect(api.calls.last.query?['cursor'], 'suite');
        expect(model.items, hasLength(2));
        expect(model.hasMore, isFalse);
      },
    );

    test('échec réseau : message affiché, reprise possible', () async {
      var fail = true;
      final api = FakeApiClient((_) {
        if (fail) return problem(500, 'server_error', 'Service indisponible.');
        return apiFixture('agency/maintenance/units');
      });
      final model = UnitSearchViewModel(
        MaintenanceCatalogService(api),
        agencyOrgId,
      );
      await model.search('Roux');
      expect(model.failure, isNotNull);
      expect(model.items, isEmpty);
      fail = false;
      await model.retry();
      expect(model.failure, isNull);
      expect(model.items.single.title, 'Résidence Le Roux · LOT-49335');
    });
  });

  group('devis', () {
    test(
      'liste : statuts du périmètre transmis, nom du prestataire résolu',
      () async {
        final api = FakeApiClient(_server);
        final model = QuotesViewModel(
          AgencyInterventionsService(api),
          MaintenanceCatalogService(api),
          agencyOrgId,
        );
        await model.load();
        final quotes = api.calls.firstWhere((c) => c.path.endsWith('/quotes'));
        expect(quotes.query?['status[]'], ['received', 'submitted']);
        final data = model.state.dataOrNull!;
        expect(data.supplierOf(data.quotes.single), '[TEST] Plomberie D');
        expect(data.quotes.single.totalGross.minor, 3000);
        await model.select(QuoteScope.all);
        expect(
          api.calls.last.query?.containsKey('status[]'),
          isFalse,
          reason: 'le périmètre « Tous » ne filtre pas',
        );
      },
    );

    test('soumission : aperçu lu, puis POST avec clé d’idempotence', () async {
      final api = FakeApiClient(_server);
      final model = QuoteSubmissionViewModel(
        AgencyInterventionsService(api),
        agencyOrgId,
        '01a29877-64d1-739f-8887-ad51450e1d28',
      );
      await model.load();
      final preview = model.state.dataOrNull!;
      expect(preview.status, QuoteStatus.received);
      expect(preview.lines.single.gross.minor, 3000);
      expect(preview.ceiling.requiresApproval, isFalse);

      final result = await model.submit();
      expect(result, isA<WriteDone>());
      final post = api.calls.firstWhere((c) => c.method == 'POST');
      expect(
        post.path,
        endsWith(
          '/interventions/01a29877-52a0-70a2-931c-f53c87854975/quotes/'
          '01a29877-64d1-739f-8887-ad51450e1d28/submit',
        ),
      );
      expect(post.headers?['Idempotency-Key'], isNotEmpty);
    });

    test(
      'soumission refusée (409) : message du serveur, aperçu relu',
      () async {
        final api = FakeApiClient((call) {
          if (call.method == 'POST') {
            return problem(
              409,
              'quote_status_invalid',
              'Ce devis a déjà été soumis.',
            );
          }
          return _server(call);
        });
        final model = QuoteSubmissionViewModel(
          AgencyInterventionsService(api),
          agencyOrgId,
          '01a29877-64d1-739f-8887-ad51450e1d28',
        );
        await model.load();
        final result = await model.submit();
        expect(result, isA<WriteRefused>());
        expect((result as WriteRefused).message, 'Ce devis a déjà été soumis.');
        expect(
          api.calls.where((c) => c.path.endsWith('/submission')),
          hasLength(2),
        );
      },
    );
  });
}
