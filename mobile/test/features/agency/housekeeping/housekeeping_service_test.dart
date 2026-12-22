import 'package:eguardimmo/core/utils/cursor_pages.dart';
import 'package:eguardimmo/features/agency/housekeeping/models/cleaning_draft.dart';
import 'package:eguardimmo/features/agency/housekeeping/models/housekeeping_enums.dart';
import 'package:eguardimmo/features/agency/housekeeping/services/housekeeping_lookup_service.dart';
import 'package:eguardimmo/features/agency/housekeeping/services/housekeeping_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'housekeeping_api.dart';
import 'housekeeping_fixtures.dart';

(FakeApiClient, HousekeepingService, HousekeepingApi) _setup() {
  final server = HousekeepingApi();
  final api = FakeApiClient(server.call);
  return (api, HousekeepingService(api), server);
}

void main() {
  group('lectures', () {
    test('tâches : aucune clé de statut sans filtre', () async {
      final (api, service, _) = _setup();
      final tasks = await service.tasks(agencyOrgId);
      expect(tasks, hasLength(4));
      expect(api.calls.single.path, '$housekeeping/tasks');
      expect(api.calls.single.query, {'per_page': 100});
    });

    test('tâches : statut envoyé au serveur', () async {
      final (api, service, _) = _setup();
      final tasks = await service.tasks(
        agencyOrgId,
        status: CleaningStatus.pending,
      );
      expect(api.calls.single.query, {'status': 'pending', 'per_page': 100});
      expect(tasks.map((t) => t.reference), ['HK-3FA201']);
    });

    test('tâches : pages suivies par curseur', () async {
      final (api, service, server) = _setup();
      final page = hkObject('tasks');
      server.script['GET /housekeeping/tasks'] = [
        {
          'data': (page['data']! as List<Object?>).take(2).toList(),
          'meta': {'has_more': true, 'next_cursor': 'suite'},
        },
        {
          'data': (page['data']! as List<Object?>).skip(2).toList(),
          'meta': {'has_more': false, 'next_cursor': null},
        },
      ];
      final tasks = await service.tasks(agencyOrgId);
      expect(tasks, hasLength(4));
      expect(api.calls.map((c) => c.query), [
        {'per_page': 100},
        {'per_page': 100, 'cursor': 'suite'},
      ]);
    });

    test(
      'tâches : liste sans fin refusée, jamais tronquée en silence',
      () async {
        final (_, service, server) = _setup();
        server.script['GET /housekeeping/tasks'] = [
          for (var i = 0; i < 10; i++)
            {
              'data': <Object?>[],
              'meta': {'has_more': true, 'next_cursor': 'encore'},
            },
        ];
        await expectLater(
          service.tasks(agencyOrgId),
          throwsA(isA<ListTruncatedException>()),
        );
      },
    );

    test('dernière tâche : une seule, ou null', () async {
      final (api, service, server) = _setup();
      final latest = await service.latestTask(agencyOrgId);
      expect(api.calls.single.query, {'per_page': 1});
      expect(latest!.reference, 'HK-3FA201');
      server.script['GET /housekeeping/tasks?per_page=1'] = [
        apiFixture('agency/housekeeping/tasks_empty'),
      ];
      expect(await service.latestTask(agencyOrgId), isNull);
    });

    test('fiche : chemin avec l’identifiant, UUID invalide refusé', () async {
      final (api, service, _) = _setup();
      final task = await service.task(agencyOrgId, inProgressTaskId);
      expect(api.calls.single.path, '$housekeeping/tasks/$inProgressTaskId');
      expect(task.items, hasLength(3));
      await expectLater(
        service.task(agencyOrgId, '../../secrets'),
        throwsA(isA<Exception>()),
      );
      expect(api.calls, hasLength(1));
    });

    test('chambres et bilan', () async {
      final (api, service, _) = _setup();
      expect(await service.rooms(agencyOrgId), hasLength(3));
      final stats = await service.stats(agencyOrgId);
      expect(stats.total, 4);
      expect(api.calls.last.query, <String, Object?>{});
    });

    test('bilan d’un jour : date ISO envoyée', () async {
      final (api, service, _) = _setup();
      await service.stats(agencyOrgId, day: DateTime(2026, 12, 20));
      expect(api.calls.single.query, {'date': '2026-12-20'});
    });

    test('réponse sans `data` : erreur de format', () async {
      final (_, service, server) = _setup();
      server.script['GET /housekeeping/stats'] = [<String, Object?>{}];
      await expectLater(service.stats(agencyOrgId), throwsFormatException);
    });
  });

  group('écritures', () {
    test('création : corps du brouillon et client_id', () async {
      final (api, service, _) = _setup();
      final draft = CleaningDraft(
        propertyId: propertyId,
        type: CleaningType.departure,
        priority: CleaningPriority.normal,
        scheduledOn: DateTime(2026, 12, 24),
      );
      final created = await service.create(
        agencyOrgId,
        draft,
        clientId: 'cle-1',
      );
      final call = api.calls.single;
      expect(call.method, 'POST');
      expect(call.path, '$housekeeping/tasks');
      expect(call.body, {...draft.toJson(), 'client_id': 'cle-1'});
      expect(created.id, createdTaskId);
    });

    test('transitions : une route par action, sans corps', () async {
      for (final action in TaskAction.values) {
        final (api, service, _) = _setup();
        await service.transition(agencyOrgId, pendingTaskId, action);
        final call = api.calls.single;
        expect(call.method, 'POST', reason: action.path);
        expect(call.path, '$housekeeping/tasks/$pendingTaskId/${action.path}');
        expect(call.body, isNull);
      }
    });

    test('transition : la tâche renvoyée est celle du serveur', () async {
      final (_, service, _) = _setup();
      final task = await service.transition(
        agencyOrgId,
        pendingTaskId,
        TaskAction.complete,
      );
      expect(task.status, CleaningStatus.completed);
    });

    test('élément de checklist : PATCH avec l’état voulu', () async {
      final (api, service, _) = _setup();
      final task = await service.setItem(
        agencyOrgId,
        inProgressTaskId,
        firstItemId,
        done: false,
      );
      final call = api.calls.single;
      expect(call.method, 'PATCH');
      expect(
        call.path,
        '$housekeeping/tasks/$inProgressTaskId/items/$firstItemId',
      );
      expect(call.body, {'done': false});
      expect(task.checklistDone, 2);
    });

    test('assignation automatique : nombre de tâches assignées', () async {
      final (api, service, server) = _setup();
      expect(await service.autoAssign(agencyOrgId), 3);
      expect(api.calls.single.path, '$housekeeping/tasks/auto-assign');
      server.script['POST /housekeeping/tasks/auto-assign'] = [
        apiFixture('agency/housekeeping/auto_assign_none'),
      ];
      expect(await service.autoAssign(agencyOrgId), 0);
    });

    test('refus du serveur : l’erreur est propagée telle quelle', () async {
      final (_, service, server) = _setup();
      server.script['POST /housekeeping/tasks/$pendingTaskId/start'] = [
        apiProblem(
          'agency/housekeeping/problem_invalid_transition',
          status: 409,
        ),
      ];
      await expectLater(
        service.transition(agencyOrgId, pendingTaskId, TaskAction.start),
        throwsA(
          isA<Object>().having((e) => e.toString(), 'message', contains('409')),
        ),
      );
    });
  });

  group('choix du formulaire', () {
    test('biens : liste paginée en entier', () async {
      final api = FakeApiClient(HousekeepingApi().call);
      final properties = await HousekeepingLookupService(api)
          .properties(agencyOrgId);
      expect(properties.map((p) => p.name), contains('Résidence Roy'));
      expect(api.calls.single.query, {'per_page': 100});
    });

    test('lots d’un bien : filtre `property` envoyé', () async {
      final api = FakeApiClient(HousekeepingApi().call);
      final units = await HousekeepingLookupService(api)
          .units(agencyOrgId, propertyId);
      expect(units, isNotEmpty);
      expect(api.calls.single.query, {'property': propertyId, 'per_page': 100});
    });

    test('lots : identifiant de bien invalide refusé', () async {
      final api = FakeApiClient(HousekeepingApi().call);
      expect(
        () => HousekeepingLookupService(api).units(agencyOrgId, 'pas-un-uuid'),
        throwsFormatException,
      );
      expect(api.calls, isEmpty);
    });

    test('membres : tous renvoyés, le tri se fait à l’usage', () async {
      final api = FakeApiClient(HousekeepingApi().call);
      final members = await HousekeepingLookupService(api).members(agencyOrgId);
      expect(members, hasLength(3));
    });
  });
}
