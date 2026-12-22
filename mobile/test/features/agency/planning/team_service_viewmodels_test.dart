import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/core/utils/cursor_pages.dart';
import 'package:eguardimmo/features/agency/planning/models/team_assignment.dart';
import 'package:eguardimmo/features/agency/planning/models/team_enums.dart';
import 'package:eguardimmo/features/agency/planning/models/team_service.dart';
import 'package:eguardimmo/features/agency/planning/models/team_unavailability.dart';
import 'package:eguardimmo/features/agency/planning/services/planning_lookup_service.dart';
import 'package:eguardimmo/features/agency/planning/services/planning_service.dart';
import 'package:eguardimmo/features/agency/planning/services/team_planning_service.dart';
import 'package:eguardimmo/features/agency/planning/viewmodels/team_detail_viewmodels.dart';
import 'package:eguardimmo/features/agency/planning/viewmodels/team_forms_viewmodel.dart';
import 'package:eguardimmo/features/agency/planning/viewmodels/team_lists_viewmodels.dart';
import 'package:eguardimmo/features/agency/planning/viewmodels/team_week_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'planning_api.dart';
import 'planning_fixtures.dart';

class _Setup(
  final PlanningApi server,
  final FakeApiClient api,
  final TeamPlanningService team,
  final PlanningService planning,
  final PlanningLookupService lookup,
) {}

_Setup _setup() {
  final server = PlanningApi();
  final api = FakeApiClient(server.call);
  return _Setup(
    server,
    api,
    TeamPlanningService(api),
    PlanningService(api),
    PlanningLookupService(api),
  );
}

const _serviceDraft = ServiceDraft(
  name: 'Service du soir',
  type: ServiceType.evening,
  startTime: '17:00',
  endTime: '22:00',
);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('service d’équipe : lectures', () {
    test('services : pagination par curseur suivie jusqu’au bout', () async {
      final s = _setup();
      final page = apiObject('agency/planning/team_services');
      s.server.script['GET /planning/services'] = [
        {
          ...page,
          'meta': {'has_more': true, 'next_cursor': 'page-2'},
        },
        {
          'data': [(page['data']! as List<Object?>).first],
          'meta': {'has_more': false, 'next_cursor': null},
        },
      ];
      final services = await s.team.services(agencyOrgId);
      expect(services, hasLength(4));
      expect(s.api.calls.map((c) => c.query), [
        {'per_page': 100},
        {'per_page': 100, 'cursor': 'page-2'},
      ]);
    });

    test(
      'services : liste toujours paginée refusée après le plafond',
      () async {
        final s = _setup();
        final endless = {
          'data': <Object?>[],
          'meta': {'has_more': true, 'next_cursor': 'encore'},
        };
        s.server.script['GET /planning/services'] = [
          for (var i = 0; i < 10; i++) endless,
        ];
        await expectLater(
          s.team.services(agencyOrgId),
          throwsA(isA<ListTruncatedException>()),
        );
      },
    );

    test('service : chemin avec l’identifiant', () async {
      final s = _setup();
      final service = await s.team.service(agencyOrgId, serviceId);
      expect(s.api.calls.single.path, '$planning/services/$serviceId');
      expect(service.name, 'Service du matin');
    });

    test(
      'identifiant qui n’est pas un UUID : refusé avant tout appel',
      () async {
        final s = _setup();
        await expectLater(
          s.team.service(agencyOrgId, '../../etc'),
          throwsA(isA<Exception>()),
        );
        expect(s.api.calls, isEmpty);
      },
    );

    test('affectations : période semi-ouverte envoyée', () async {
      final s = _setup();
      final list = await s.team.assignments(
        agencyOrgId,
        from: DateTime(2026, 12, 21),
        to: DateTime(2026, 12, 28),
      );
      expect(list, hasLength(2));
      expect(s.api.calls.single.path, '$planning/assignments');
      expect(s.api.calls.single.query, {
        'from': '2026-12-21',
        'to': '2026-12-28',
      });
    });

    test('indisponibilités : sans période, aucune clé de dates', () async {
      final s = _setup();
      await s.team.unavailabilities(agencyOrgId);
      expect(s.api.calls.single.query, {'per_page': 100});
    });

    test('indisponibilités : avec période', () async {
      final s = _setup();
      await s.team.unavailabilities(
        agencyOrgId,
        from: DateTime(2026, 12, 21),
        to: DateTime(2026, 12, 28),
      );
      expect(s.api.calls.single.query, {
        'from': '2026-12-21',
        'to': '2026-12-28',
        'per_page': 100,
      });
    });

    test('statistiques : route et période', () async {
      final s = _setup();
      final stats = await s.team.stats(
        agencyOrgId,
        from: DateTime(2026, 12, 21),
        to: DateTime(2026, 12, 28),
      );
      expect(s.api.calls.single.path, '$planning/team/stats');
      expect(s.api.calls.single.query, {
        'from': '2026-12-21',
        'to': '2026-12-28',
      });
      expect(stats.servicesTotal, 3);
    });

    test(
      'réponse sans `data` : erreur de format, pas de valeur vide',
      () async {
        final s = _setup();
        s.server.script['GET /planning/team/stats'] = [<String, Object?>{}];
        await expectLater(
          s.team.stats(
            agencyOrgId,
            from: DateTime(2026, 12, 21),
            to: DateTime(2026, 12, 28),
          ),
          throwsFormatException,
        );
      },
    );
  });

  group('service d’équipe : écritures', () {
    test('création de service : POST du brouillon', () async {
      final s = _setup();
      final created = await s.team.createService(agencyOrgId, _serviceDraft);
      final call = s.api.calls.single;
      expect(call.method, 'POST');
      expect(call.path, '$planning/services');
      expect(call.body, _serviceDraft.toJson());
      expect(created.reference, 'SRV-0004');
    });

    test('publication : POST sans corps sur /publish', () async {
      final s = _setup();
      final published = await s.team.publishService(
        agencyOrgId,
        draftServiceId,
      );
      final call = s.api.calls.single;
      expect(call.method, 'POST');
      expect(call.path, '$planning/services/$draftServiceId/publish');
      expect(call.body, isNull);
      expect(published.isPublished, isTrue);
    });

    test('suppression de service : DELETE', () async {
      final s = _setup();
      await s.team.deleteService(agencyOrgId, draftServiceId);
      expect(s.api.calls.single.method, 'DELETE');
      expect(s.api.calls.single.path, '$planning/services/$draftServiceId');
    });

    test('création d’affectation : date au format ISO et notes', () async {
      final s = _setup();
      final created = await s.team.createAssignment(
        agencyOrgId,
        AssignmentDraft(
          serviceId: serviceId,
          userId: colleagueUserId,
          onDate: DateTime(2026, 12, 24),
          notes: 'Clés',
        ),
      );
      expect(s.api.calls.single.body, {
        'service_id': serviceId,
        'user_id': colleagueUserId,
        'on_date': '2026-12-24',
        'notes': 'Clés',
      });
      expect(created.id, isNotEmpty);
    });

    test('suppression d’affectation : DELETE', () async {
      final s = _setup();
      await s.team.deleteAssignment(agencyOrgId, assignmentId);
      expect(s.api.calls.single.method, 'DELETE');
      expect(s.api.calls.single.path, '$planning/assignments/$assignmentId');
    });

    test('création d’indisponibilité : bornes au format ISO', () async {
      final s = _setup();
      await s.team.createUnavailability(
        agencyOrgId,
        UnavailabilityDraft(
          userId: selfUserId,
          type: UnavailabilityType.sick,
          startOn: DateTime(2026, 12, 28),
          endOn: DateTime(2026, 12, 29),
          reason: 'Grippe',
        ),
      );
      expect(s.api.calls.single.path, '$planning/unavailabilities');
      expect(s.api.calls.single.body, {
        'user_id': selfUserId,
        'type': 'sick',
        'start_on': '2026-12-28',
        'end_on': '2026-12-29',
        'reason': 'Grippe',
      });
    });

    test('approbation : POST sur /approve', () async {
      final s = _setup();
      final approved = await s.team.approveUnavailability(
        agencyOrgId,
        unavailabilityId,
      );
      expect(
        s.api.calls.single.path,
        '$planning/unavailabilities/$unavailabilityId/approve',
      );
      expect(approved.isApproved, isTrue);
    });

    test('suppression d’indisponibilité : DELETE', () async {
      final s = _setup();
      await s.team.deleteUnavailability(agencyOrgId, unavailabilityId);
      expect(s.api.calls.single.method, 'DELETE');
    });
  });

  group('semaine', () {
    TeamWeekViewModel week(_Setup s) => TeamWeekViewModel(
      s.team,
      s.planning,
      agencyOrgId,
      AppClock(read: () => monday),
    );

    test('semaine en cours : quatre lectures et plan assemblé', () async {
      final s = _setup();
      final viewModel = week(s);
      await viewModel.load();
      final plan = viewModel.state.dataOrNull!;
      expect(viewModel.isCurrent, isTrue);
      expect(viewModel.layer, WeekLayer.all);
      expect(plan.week.monday, DateTime(2026, 12, 21));
      expect(plan.assignments, hasLength(2));
      expect(plan.unavailabilities, hasLength(2));
      expect(plan.events, hasLength(3));
      expect(s.api.calls.map((c) => c.path).toSet(), {
        '$planning/assignments',
        '$planning/unavailabilities',
        '$planning/events',
        '$planning/tasks',
      });
      final tasks = s.api.calls.singleWhere((c) => c.path == '$planning/tasks');
      expect(tasks.query!['due_from'], '2026-12-21');
      expect(tasks.query!['due_to'], '2026-12-27');
    });

    test('semaine suivante : fenêtre décalée, plus « en cours »', () async {
      final s = _setup();
      final viewModel = week(s);
      await viewModel.load();
      s.api.calls.clear();
      await viewModel.shift(1);
      expect(viewModel.isCurrent, isFalse);
      final events = s.api.calls.singleWhere(
        (c) => c.path == '$planning/events',
      );
      expect(events.query, {'from': '2026-12-28', 'to': '2027-01-04'});
    });

    test('retour à aujourd’hui : rechargement seulement si décalé', () async {
      final s = _setup();
      final viewModel = week(s);
      await viewModel.load();
      s.api.calls.clear();
      await viewModel.goToday();
      expect(s.api.calls, isEmpty);
      await viewModel.shift(-1);
      s.api.calls.clear();
      await viewModel.goToday();
      expect(viewModel.isCurrent, isTrue);
      expect(s.api.calls, isNotEmpty);
    });

    test('aller à la semaine d’un jour donné', () async {
      final s = _setup();
      final viewModel = week(s);
      await viewModel.load();
      await viewModel.showWeekOf(DateTime(2027, 1, 6));
      expect(viewModel.week.monday, DateTime(2027, 1, 4));
      s.api.calls.clear();
      await viewModel.showWeekOf(DateTime(2027, 1, 7));
      expect(s.api.calls, isNotEmpty);
    });

    test('calque : filtre l’affichage sans relire le serveur', () async {
      final s = _setup();
      final viewModel = week(s);
      await viewModel.load();
      s.api.calls.clear();
      viewModel.setLayer(WeekLayer.events);
      expect(viewModel.layer, WeekLayer.events);
      expect(s.api.calls, isEmpty);
    });

    test('une lecture en échec fait échouer la semaine entière', () async {
      final s = _setup();
      s.server.script['GET /planning/assignments'] = [networkFailure()];
      final viewModel = week(s);
      await viewModel.load();
      expect(viewModel.state, isA<Failed<Object?>>());
    });
  });

  group('listes', () {
    test('services : filtre par statut sans relire le serveur', () async {
      final s = _setup();
      final viewModel = TeamServicesViewModel(s.team, agencyOrgId);
      await viewModel.load();
      final all = viewModel.state.dataOrNull!;
      expect(viewModel.visible(all), hasLength(3));
      s.api.calls.clear();
      viewModel.setFilter(ServiceFilter.draft);
      expect(viewModel.visible(all).map((e) => e.reference), ['SRV-0002']);
      viewModel.setFilter(ServiceFilter.published);
      expect(viewModel.visible(all).map((e) => e.reference), ['SRV-0001']);
      viewModel.setFilter(ServiceFilter.archived);
      expect(viewModel.visible(all).map((e) => e.reference), ['SRV-0003']);
      expect(s.api.calls, isEmpty);
    });

    test('indisponibilités : en attente / approuvées', () async {
      final s = _setup();
      final viewModel = TeamUnavailabilitiesViewModel(s.team, agencyOrgId);
      await viewModel.load();
      final all = viewModel.state.dataOrNull!;
      expect(viewModel.visible(all), hasLength(2));
      viewModel.setFilter(UnavailabilityFilter.pending);
      expect(viewModel.visible(all).single.isApproved, isFalse);
      viewModel.setFilter(UnavailabilityFilter.approved);
      expect(viewModel.visible(all).single.isApproved, isTrue);
    });

    test(
      'statistiques : compteurs du serveur et agenda de la semaine',
      () async {
        final s = _setup();
        final viewModel = TeamStatsViewModel(
          s.team,
          s.planning,
          agencyOrgId,
          AppClock(read: () => monday),
        );
        await viewModel.load();
        final overview = viewModel.state.dataOrNull!;
        expect(overview.stats.servicesTotal, 3);
        expect(overview.eventCount, 2);
        expect(overview.taskCount, 1);
      },
    );
  });

  group('choix des feuilles de création', () {
    TeamFormsViewModel forms(_Setup s) =>
        TeamFormsViewModel(s.team, s.lookup, agencyOrgId);

    test('collaborateurs actifs et services publiés seulement', () async {
      final s = _setup();
      final viewModel = forms(s);
      await viewModel.load();
      final lookups = viewModel.state.dataOrNull!;
      expect(lookups.collaborators.every((m) => m.isAssignable), isTrue);
      expect(lookups.collaborators.map((m) => m.userId), contains(selfUserId));
      expect(lookups.publishedServices.map((e) => e.reference), ['SRV-0001']);
    });

    test('création de service : écriture envoyée une fois', () async {
      final s = _setup();
      final viewModel = forms(s);
      final result = await viewModel.createService(_serviceDraft);
      expect(result, isA<WriteDone>());
      expect(s.api.calls.where((c) => c.method == 'POST'), hasLength(1));
    });

    test('création d’affectation en doublon : refus lisible', () async {
      final s = _setup();
      s.server.script['POST /planning/assignments'] = [
        apiProblem('agency/planning/problem_assignment_duplicate', status: 409),
      ];
      final result = await forms(s).createAssignment(
        AssignmentDraft(
          serviceId: serviceId,
          userId: selfUserId,
          onDate: DateTime(2026, 12, 22),
        ),
      );
      expect(result, isA<WriteRefused>());
      expect((result as WriteRefused).status, 409);
      expect(result.message, isNotEmpty);
    });

    test('création d’indisponibilité : accord du serveur', () async {
      final s = _setup();
      final result = await forms(s).createUnavailability(
        UnavailabilityDraft(
          userId: selfUserId,
          type: UnavailabilityType.leave,
          startOn: DateTime(2026, 12, 28),
          endOn: DateTime(2026, 12, 29),
        ),
      );
      expect(result, isA<WriteDone>());
      expect(
        s.api.calls.singleWhere((c) => c.method == 'POST').path,
        '$planning/unavailabilities',
      );
    });
  });

  group('fiche de service', () {
    TeamServiceViewModel vm(_Setup s, String id) =>
        TeamServiceViewModel(s.team, agencyOrgId, id);

    test('lecture d’un brouillon', () async {
      final s = _setup();
      final viewModel = vm(s, draftServiceId);
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.isDraft, isTrue);
      expect(viewModel.gone, isFalse);
    });

    test('introuvable (404) : fiche disparue', () async {
      final s = _setup();
      s.server.script['GET /planning/services/$serviceId'] = [
        apiProblem('agency/planning/problem_service_not_found', status: 404),
      ];
      final viewModel = vm(s, serviceId);
      await viewModel.load();
      expect(viewModel.gone, isTrue);
      expect(viewModel.state, isA<Failed<Object?>>());
    });

    test('panne réseau : pas disparue, réessayable', () async {
      final s = _setup();
      s.server.script['GET /planning/services/$serviceId'] = [networkFailure()];
      final viewModel = vm(s, serviceId);
      await viewModel.load();
      expect(viewModel.gone, isFalse);
      expect(viewModel.state, isA<Failed<Object?>>());
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.id, serviceId);
    });

    test('publication : POST puis fiche relue', () async {
      final s = _setup();
      final viewModel = vm(s, draftServiceId);
      await viewModel.load();
      s.api.calls.clear();
      final result = await viewModel.publish();
      expect(result, isA<WriteDone>());
      expect(s.api.calls.map((c) => '${c.method} ${c.path}'), [
        'POST $planning/services/$draftServiceId/publish',
        'GET $planning/services/$draftServiceId',
      ]);
    });

    test('publication déjà faite (409) : refus et fiche relue', () async {
      final s = _setup();
      s.server.script['POST /planning/services/$draftServiceId/publish'] = [
        apiProblem('agency/planning/problem_service_not_draft', status: 409),
      ];
      final viewModel = vm(s, draftServiceId);
      await viewModel.load();
      s.api.calls.clear();
      final result = await viewModel.publish();
      expect(result, isA<WriteRefused>());
      expect(s.api.calls.last.method, 'GET');
    });

    test('suppression : DELETE puis fiche disparue', () async {
      final s = _setup();
      final viewModel = vm(s, draftServiceId);
      await viewModel.load();
      final result = await viewModel.delete();
      expect(result, isA<WriteDone>());
      expect(viewModel.gone, isTrue);
    });

    test(
      'suppression d’un service déjà supprimé (404) : disparue aussi',
      () async {
        final s = _setup();
        s.server.script['DELETE /planning/services/$draftServiceId'] = [
          apiProblem('agency/planning/problem_service_not_found', status: 404),
        ];
        final viewModel = vm(s, draftServiceId);
        await viewModel.load();
        final result = await viewModel.delete();
        expect(result, isA<WriteRefused>());
        expect(viewModel.gone, isTrue);
      },
    );
  });

  group('fiche d’affectation', () {
    test('lecture puis suppression', () async {
      final s = _setup();
      final viewModel = TeamAssignmentViewModel(
        s.team,
        agencyOrgId,
        assignmentId,
      );
      await viewModel.load();
      expect(
        viewModel.state.dataOrNull!.notes,
        'Prévoir les clés du bâtiment B.',
      );
      final result = await viewModel.delete();
      expect(result, isA<WriteDone>());
      expect(viewModel.gone, isTrue);
    });

    test('affectation disparue côté serveur', () async {
      final s = _setup();
      s.server.script['GET /planning/assignments/$assignmentId'] = [
        apiProblem('agency/planning/problem_assignment_not_found', status: 404),
      ];
      final viewModel = TeamAssignmentViewModel(
        s.team,
        agencyOrgId,
        assignmentId,
      );
      await viewModel.load();
      expect(viewModel.gone, isTrue);
    });

    test('suppression en panne réseau : fiche conservée', () async {
      final s = _setup();
      s.server.script['DELETE /planning/assignments/$assignmentId'] = [
        networkFailure(),
      ];
      final viewModel = TeamAssignmentViewModel(
        s.team,
        agencyOrgId,
        assignmentId,
      );
      await viewModel.load();
      final result = await viewModel.delete();
      expect(result, isA<WriteRefused>());
      expect(viewModel.gone, isFalse);
    });
  });

  group('fiche d’indisponibilité', () {
    TeamUnavailabilityViewModel vm(_Setup s, String id) =>
        TeamUnavailabilityViewModel(s.team, agencyOrgId, id);

    test('approbation : POST puis fiche relue', () async {
      final s = _setup();
      final viewModel = vm(s, unavailabilityId);
      await viewModel.load();
      s.api.calls.clear();
      final result = await viewModel.approve();
      expect(result, isA<WriteDone>());
      expect(s.api.calls.map((c) => '${c.method} ${c.path}'), [
        'POST $planning/unavailabilities/$unavailabilityId/approve',
        'GET $planning/unavailabilities/$unavailabilityId',
      ]);
    });

    test('déjà approuvée (409) : refus et relecture', () async {
      final s = _setup();
      s
          .server
          .script['POST /planning/unavailabilities/$unavailabilityId/approve'] = [
        apiProblem(
          'agency/planning/problem_unavailability_approved',
          status: 409,
        ),
      ];
      final viewModel = vm(s, unavailabilityId);
      await viewModel.load();
      s.api.calls.clear();
      final result = await viewModel.approve();
      expect(result, isA<WriteRefused>());
      expect(s.api.calls.last.method, 'GET');
    });

    test('suppression : fiche disparue', () async {
      final s = _setup();
      final viewModel = vm(s, unavailabilityId);
      await viewModel.load();
      expect(await viewModel.delete(), isA<WriteDone>());
      expect(viewModel.gone, isTrue);
    });

    test('indisponibilité introuvable', () async {
      final s = _setup();
      s.server.script['GET /planning/unavailabilities/$unavailabilityId'] = [
        apiProblem(
          'agency/planning/problem_unavailability_not_found',
          status: 404,
        ),
      ];
      final viewModel = vm(s, unavailabilityId);
      await viewModel.load();
      expect(viewModel.gone, isTrue);
    });
  });
}
