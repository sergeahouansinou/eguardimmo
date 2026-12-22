import 'package:eguardimmo/features/agency/planning/models/planning_drafts.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_enums.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_parts.dart';
import 'package:eguardimmo/features/agency/planning/services/planning_lookup_service.dart';
import 'package:eguardimmo/features/agency/planning/services/planning_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import 'planning_api.dart';
import 'planning_fixtures.dart';

(FakeApiClient, PlanningService, PlanningApi) _setup() {
  final server = PlanningApi();
  final api = FakeApiClient(server.call);
  return (api, PlanningService(api), server);
}

final _draft = EventDraft(
  kind: EventKind.appointment,
  title: 'Rendez-vous',
  startsOn: DateTime(2026, 12, 23),
  startTime: '10:30',
  recurrence: Recurrence.weekly,
  recurrenceUntil: DateTime(2027, 1, 20),
  reminderOffsetMinutes: 60,
  propertyId: 'p1',
  unitId: 'u1',
  attendees: const [
    EventAttendee(userId: selfUserId),
    EventAttendee(partyId: 'c1'),
  ],
);

void main() {
  test('occurrences : fenêtre [from, to[ et filtres envoyés', () async {
    final (api, service, _) = _setup();
    final list = await service.occurrences(
      agencyOrgId,
      from: DateTime(2026, 12, 21),
      to: DateTime(2026, 12, 28),
      kind: EventKind.visit,
      mineOnly: true,
    );
    expect(list, hasLength(3));
    final call = api.calls.single;
    expect(call.path, '$planning/events');
    expect(call.query, {
      'from': '2026-12-21',
      'to': '2026-12-28',
      'kind': 'visit',
      'collaborator': 'me',
    });
  });

  test('occurrences : sans filtre, aucune clé superflue', () async {
    final (api, service, _) = _setup();
    await service.occurrences(
      agencyOrgId,
      from: DateTime(2026, 12, 1),
      to: DateTime(2026, 12, 8),
    );
    expect(api.calls.single.query, {'from': '2026-12-01', 'to': '2026-12-08'});
  });

  test('création d’événement : corps complet, valeurs vides à null', () async {
    final (api, service, _) = _setup();
    await service.createEvent(agencyOrgId, _draft);
    final call = api.calls.single;
    expect(call.method, 'POST');
    expect(call.path, '$planning/events');
    expect(call.body, {
      'kind': 'appointment',
      'title': 'Rendez-vous',
      'notes': null,
      'starts_on': '2026-12-23',
      'start_time': '10:30',
      'recurrence': 'weekly',
      'recurrence_until': '2027-01-20',
      'reminder_offset_minutes': 60,
      'property_id': 'p1',
      'unit_id': 'u1',
      'lease_id': null,
      'attendees': [
        {'user_id': selfUserId},
        {'party_id': 'c1'},
      ],
    });
  });

  test('modification d’événement : lock_version avec toute la série', () async {
    final (api, service, _) = _setup();
    final event = await service.updateEvent(
      agencyOrgId,
      eventId,
      _draft,
      lockVersion: 1,
    );
    final call = api.calls.single;
    expect(call.method, 'PATCH');
    expect(call.path, '$planning/events/$eventId');
    final body = call.body! as Map<String, Object?>;
    expect(body['lock_version'], 1);
    expect(body['title'], 'Rendez-vous');
    expect(body['attendees'], hasLength(2));
    expect(event.id, eventId);
  });

  test('annulation d’événement : POST sans corps', () async {
    final (api, service, _) = _setup();
    final event = await service.cancelEvent(agencyOrgId, eventId);
    expect(api.calls.single.method, 'POST');
    expect(api.calls.single.path, '$planning/events/$eventId/cancel');
    expect(api.calls.single.body, isNull);
    expect(event.isCancelled, isTrue);
  });

  test('identifiant d’événement qui n’est pas un UUID : refusé', () {
    final (api, service, _) = _setup();
    expect(
      () => service.event(agencyOrgId, '../members'),
      throwsFormatException,
    );
    expect(api.calls, isEmpty);
  });

  test('tâches : filtre, mes tâches, période et page de 100', () async {
    final (api, service, _) = _setup();
    final list = await service.tasks(
      agencyOrgId,
      filter: TaskFilter.open,
      mineOnly: true,
      dueFrom: DateTime(2026, 12, 21),
      dueTo: DateTime(2026, 12, 28),
    );
    expect(api.calls.single.query, {
      'status': 'open',
      'assignee': 'me',
      'due_from': '2026-12-21',
      'due_to': '2026-12-28',
      'per_page': 100,
    });
    expect(list.single.id, taskId);
  });

  test('tâches : chaque filtre a sa requête', () async {
    final (api, service, _) = _setup();
    for (final filter in TaskFilter.values) {
      await service.tasks(agencyOrgId, filter: filter);
    }
    expect(
      [for (final c in api.calls) c.query],
      [
        {'with_cancelled': 1, 'per_page': 100},
        {'status': 'open', 'per_page': 100},
        {'overdue': 1, 'per_page': 100},
        {'status': 'done', 'per_page': 100},
        {'status': 'cancelled', 'per_page': 100},
      ],
    );
  });

  test('tâches : recherche rognée, absente si vide', () async {
    final (api, service, _) = _setup();
    await service.tasks(agencyOrgId, query: '  compteurs ');
    await service.tasks(agencyOrgId, query: '   ');
    expect(api.calls[0].query, {'q': 'compteurs', 'per_page': 100});
    expect(api.calls[1].query, {'per_page': 100});
  });

  test('tâches : suit next_cursor jusqu’à la dernière page', () async {
    final first = {
      ...fixtureData('tasks'),
      'meta': {
        ...(fixtureData('tasks')['meta']! as Map<String, Object?>),
        'has_more': true,
        'next_cursor': 'page-2',
      },
    };
    final cursors = <Object?>[];
    final api = FakeApiClient((call) {
      cursors.add(call.query?['cursor']);
      return call.query?['cursor'] == null ? first : fixtureData('tasks');
    });
    final list = await PlanningService(api).tasks(agencyOrgId);
    expect(cursors, [null, 'page-2']);
    expect(list, hasLength(8));
  });

  test(
    'création de tâche : client_id = clé d’idempotence dans le corps',
    () async {
      final (api, service, _) = _setup();
      final draft = TaskDraft(
        title: 'Relever les compteurs',
        dueOn: DateTime(2026, 12, 22),
        priority: TaskPriority.urgent,
        assigneeUserId: selfUserId,
        remindDaysBefore: 2,
        propertyId: 'p1',
      );
      await service.createTask(
        agencyOrgId,
        draft,
        clientId: '0a1b2c3d-1111-4222-8333-444455556666',
      );
      final call = api.calls.single;
      expect(call.method, 'POST');
      expect(call.path, '$planning/tasks');
      expect(call.body, {
        'title': 'Relever les compteurs',
        'due_on': '2026-12-22',
        'assignee_user_id': selfUserId,
        'priority': 'urgent',
        'remind_days_before': 2,
        'property_id': 'p1',
        'unit_id': null,
        'lease_id': null,
        'client_id': '0a1b2c3d-1111-4222-8333-444455556666',
      });
    },
  );

  test(
    'modification de tâche : PATCH avec lock_version, sans client_id',
    () async {
      final (api, service, _) = _setup();
      final draft = TaskDraft(
        title: 'Titre',
        dueOn: DateTime(2026, 12, 30),
        priority: TaskPriority.low,
      );
      await service.updateTask(agencyOrgId, taskId, draft, lockVersion: 4);
      final call = api.calls.single;
      expect(call.method, 'PATCH');
      expect(call.path, '$planning/tasks/$taskId');
      final body = call.body! as Map<String, Object?>;
      expect(body['lock_version'], 4);
      expect(body['assignee_user_id'], isNull);
      expect(body.containsKey('client_id'), isFalse);
    },
  );

  test('terminer, rouvrir, annuler : POST sans corps sur la tâche', () async {
    final (api, service, _) = _setup();
    await service.completeTask(agencyOrgId, taskId);
    await service.reopenTask(agencyOrgId, taskId);
    await service.cancelTask(agencyOrgId, taskId);
    expect(
      [for (final c in api.calls) c.path],
      [
        '$planning/tasks/$taskId/complete',
        '$planning/tasks/$taskId/reopen',
        '$planning/tasks/$taskId/cancel',
      ],
    );
    expect(api.calls.every((c) => c.body == null), isTrue);
  });

  test('actions groupées : corps et décompte du serveur', () async {
    final (api, service, _) = _setup();
    expect(await service.bulkComplete(agencyOrgId, [taskId, taskId]), 2);
    expect(
      await service.bulkPostpone(agencyOrgId, [taskId], DateTime(2027, 1, 5)),
      1,
    );
    expect(await service.bulkAssign(agencyOrgId, [taskId], colleagueUserId), 1);
    expect(api.calls[0].path, '$planning/tasks/bulk/complete');
    expect(api.calls[0].body, {
      'ids': [taskId, taskId],
    });
    expect(api.calls[1].body, {
      'ids': [taskId],
      'due_on': '2027-01-05',
    });
    expect(api.calls[2].body, {
      'ids': [taskId],
      'assignee_user_id': colleagueUserId,
    });
  });

  test('visites : liste des interventions filtrée par période', () async {
    final (api, service, _) = _setup();
    final visits = await service.interventionVisits(
      agencyOrgId,
      from: DateTime(2026, 12, 21),
      to: DateTime(2026, 12, 28),
    );
    expect(api.calls.single.path, '/org/$agencyOrgId/interventions');
    expect(api.calls.single.query, {
      'due_from': '2026-12-21',
      'due_to': '2026-12-28',
      'per_page': 100,
    });
    expect(visits, hasLength(5));
  });

  group('références', () {
    test('membres, contacts avec recherche, lots d’un bien', () async {
      final (api, _, _) = _setup();
      final lookup = PlanningLookupService(api);
      expect(await lookup.members(agencyOrgId), hasLength(3));
      final contacts = await lookup.contacts(agencyOrgId, query: ' Camille ');
      expect(contacts.map((c) => c.name), contains('Camille Hernandez'));
      final units = await lookup.units(
        agencyOrgId,
        '01a24d16-88e2-70c7-8822-c3660b07f14c',
      );
      expect(units.single.reference, 'LOT-49335');
      expect(api.calls[1].query, {'per_page': 25, 'q': 'Camille'});
      expect(api.calls[2].query, {
        'property': '01a24d16-88e2-70c7-8822-c3660b07f14c',
        'per_page': 100,
      });
    });

    test('un identifiant de bien invalide ne part pas vers l’API', () {
      final (api, _, _) = _setup();
      expect(
        () => PlanningLookupService(api).units(agencyOrgId, 'abc/../x'),
        throwsFormatException,
      );
      expect(api.calls, isEmpty);
    });
  });
}
