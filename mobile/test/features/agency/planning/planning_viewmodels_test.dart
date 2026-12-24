import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/planning/models/agenda_entry.dart';
import 'package:eguardimmo/features/agency/planning/models/agenda_period.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_drafts.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_enums.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_event.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_parts.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_task.dart';
import 'package:eguardimmo/features/agency/planning/services/planning_lookup_service.dart';
import 'package:eguardimmo/features/agency/planning/services/planning_service.dart';
import 'package:eguardimmo/features/agency/planning/viewmodels/agenda_viewmodel.dart';
import 'package:eguardimmo/features/agency/planning/viewmodels/event_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/planning/viewmodels/event_viewmodel.dart';
import 'package:eguardimmo/features/agency/planning/viewmodels/task_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/planning/viewmodels/task_viewmodel.dart';
import 'package:eguardimmo/features/agency/planning/viewmodels/tasks_viewmodel.dart';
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
  final PlanningService service,
  final PlanningLookupService lookup,
) {}

_Setup _setup() {
  final server = PlanningApi();
  final api = FakeApiClient(server.call);
  return _Setup(server, api, PlanningService(api), PlanningLookupService(api));
}

final _taskDraft = TaskDraft(
  title: 'Relever les compteurs',
  dueOn: DateTime(2026, 12, 22),
  priority: TaskPriority.normal,
  assigneeUserId: selfUserId,
);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('agenda', () {
    AgendaViewModel agenda(_Setup s) =>
        AgendaViewModel(s.service, agencyOrgId, AppClock(read: () => monday));

    test('semaine courante : trois sources lues et fusionnées', () async {
      final s = _setup();
      final viewModel = agenda(s);
      await viewModel.load();
      final data = viewModel.state.dataOrNull!;
      expect(data.period.from, DateTime(2026, 12, 21));
      expect(data.entries, hasLength(5));
      expect(data.conflicts.count, 3);
      final paths = s.api.calls.map((c) => c.path).toSet();
      expect(paths, {
        '$planning/events',
        '$planning/tasks',
        '/org/$agencyOrgId/interventions',
      });
      final tasksCall = s.api.calls.firstWhere(
        (c) => c.path == '$planning/tasks',
      );
      expect(tasksCall.query!['due_from'], '2026-12-21');
      expect(tasksCall.query!['due_to'], '2026-12-28');
      expect(tasksCall.query!.containsKey('tab'), isFalse);
    });

    test('période suivante et retour à aujourd’hui', () async {
      final s = _setup();
      final viewModel = agenda(s);
      await viewModel.load();
      await viewModel.shift(1);
      expect(viewModel.period.from, DateTime(2026, 12, 28));
      expect(viewModel.isCurrent, isFalse);
      final events = s.api.calls.where((c) => c.path == '$planning/events');
      expect(events.last.query!['from'], '2026-12-28');
      expect(events.last.query!['to'], '2027-01-04');
      await viewModel.goToday();
      expect(viewModel.period.from, DateTime(2026, 12, 21));
      expect(viewModel.isCurrent, isTrue);
    });

    test(
      'vue mois : fenêtre de 31 jours, bien sous les 62 jours du serveur',
      () async {
        final s = _setup();
        final viewModel = agenda(s);
        await viewModel.setScope(AgendaScope.month);
        final period = viewModel.period;
        expect(period.to.difference(period.from).inDays, 31);
        expect(period.from, DateTime(2026, 12));
        final entries = viewModel.state.dataOrNull!.entries;
        expect(entries.whereType<EventEntry>(), hasLength(3));
        expect(entries.whereType<VisitEntry>(), hasLength(3));
      },
    );

    test(
      'filtres : type d’événement et « mes événements » partent au serveur',
      () async {
        final s = _setup();
        final viewModel = agenda(s);
        await viewModel.setKind(EventKind.visit);
        await viewModel.setMineOnly(value: true);
        final query = s.api.calls
            .lastWhere((c) => c.path == '$planning/events')
            .query!;
        expect(query['kind'], 'visit');
        expect(query['collaborator'], 'me');
      },
    );

    test('le calque ne recharge rien et ne change pas les conflits', () async {
      final s = _setup();
      final viewModel = agenda(s);
      await viewModel.load();
      final before = s.api.calls.length;
      viewModel.setLayer(AgendaLayer.tasks);
      expect(s.api.calls.length, before);
      expect(viewModel.layer, AgendaLayer.tasks);
      expect(viewModel.state.dataOrNull!.conflicts.count, 3);
    });

    test(
      'une source en échec : l’agenda échoue avec le message du serveur',
      () async {
        final s = _setup();
        s.server.script['GET /interventions'] = [
          problem(
            503,
            'service_unavailable',
            'Service momentanément indisponible.',
          ),
        ];
        final viewModel = agenda(s);
        await viewModel.load();
        final state = viewModel.state;
        expect(state, isA<Failed<AgendaData>>());
        expect(
          (state as Failed<AgendaData>).message,
          'Service momentanément indisponible.',
        );
      },
    );
  });

  group('liste des tâches', () {
    test('filtre « Toutes » par défaut : annulées comprises', () async {
      final s = _setup();
      final viewModel = TasksViewModel(s.service, s.lookup, agencyOrgId);
      await viewModel.load();
      final tasks = viewModel.state.dataOrNull!;
      expect(s.api.calls.single.query!['with_cancelled'], 1);
      expect(viewModel.filter, TaskFilter.all);
      expect(tasks.map((t) => t.id), [
        overdueTaskId,
        taskId,
        doneTaskId,
        cancelledTaskId,
      ]);
    });

    test('tri : ouvertes par échéance, puis terminées, puis annulées', () {
      final tasks = (fixtureData('tasks')['data']! as List<Object?>)
          .cast<Map<String, Object?>>()
          .map(PlanningTask.fromJson)
          .toList()
          .reversed
          .toList();
      expect(TasksViewModel.sorted(tasks).map((t) => t.status), [
        TaskStatus.open,
        TaskStatus.open,
        TaskStatus.done,
        TaskStatus.cancelled,
      ]);
      expect(TasksViewModel.sorted(tasks).first.dueOn, DateTime(2026, 12));
    });

    test('changer de filtre recharge et vide la sélection', () async {
      final s = _setup();
      final viewModel = TasksViewModel(s.service, s.lookup, agencyOrgId);
      await viewModel.load();
      viewModel.toggleSelecting();
      viewModel.toggle(taskId);
      expect(viewModel.selecting, isTrue);
      await viewModel.setFilter(TaskFilter.done);
      expect(viewModel.selected, isEmpty);
      expect(s.api.calls.last.query!['status'], 'done');
      expect(viewModel.state.dataOrNull!.single.id, doneTaskId);
    });

    test('même filtre : aucune requête de plus', () async {
      final s = _setup();
      final viewModel = TasksViewModel(s.service, s.lookup, agencyOrgId);
      await viewModel.load();
      await viewModel.setFilter(TaskFilter.all);
      await viewModel.setMineOnly(value: false);
      await viewModel.setQuery('');
      expect(s.api.calls, hasLength(1));
    });

    test('« Mes tâches » : filtre assignee=me', () async {
      final s = _setup();
      final viewModel = TasksViewModel(s.service, s.lookup, agencyOrgId);
      await viewModel.load();
      await viewModel.setMineOnly(value: true);
      expect(s.api.calls.last.query!['assignee'], 'me');
      expect(viewModel.state.dataOrNull!.map((t) => t.id), [
        taskId,
        doneTaskId,
      ]);
    });

    test('recherche : terme rogné envoyé au serveur', () async {
      final s = _setup();
      final viewModel = TasksViewModel(s.service, s.lookup, agencyOrgId);
      await viewModel.load();
      await viewModel.setQuery('  responsable ');
      expect(s.api.calls.last.query!['q'], 'responsable');
      expect(viewModel.query, 'responsable');
      expect(viewModel.state.dataOrNull!.single.id, overdueTaskId);
    });

    test(
      'terminer la sélection : une seule requête, puis rechargement',
      () async {
        final s = _setup();
        final viewModel = TasksViewModel(s.service, s.lookup, agencyOrgId);
        await viewModel.load();
        viewModel.toggleSelecting();
        viewModel.toggle(taskId);
        final result = await viewModel.completeSelected();
        expect(result, isA<WriteDone>());
        final post = s.api.calls.singleWhere((c) => c.method == 'POST');
        expect(post.path, '$planning/tasks/bulk/complete');
        expect(post.body, {
          'ids': [taskId],
        });
        expect(viewModel.selecting, isFalse);
        expect(s.api.calls.last.method, 'GET');
      },
    );

    test(
      'action groupée refusée : message du serveur, sélection conservée',
      () async {
        final s = _setup();
        s.server.script['POST /planning/tasks/bulk/postpone'] = [
          apiProblem('agency/planning/problem_task_not_open', status: 409),
        ];
        final viewModel = TasksViewModel(s.service, s.lookup, agencyOrgId);
        await viewModel.load();
        viewModel.toggle(taskId);
        final result = await viewModel.postponeSelected(DateTime(2027, 1, 5));
        expect(result, isA<WriteRefused>());
        expect((result as WriteRefused).status, 409);
        expect(result.message, isNotEmpty);
        expect(viewModel.selected, {taskId});
      },
    );

    test(
      'tâche disparue (404) : la sélection est purgée après relecture',
      () async {
        final s = _setup();
        s.server.script['POST /planning/tasks/bulk/assign'] = [
          apiProblem(
            'agency/planning/problem_bulk_task_not_found',
            status: 404,
          ),
        ];
        final viewModel = TasksViewModel(s.service, s.lookup, agencyOrgId);
        await viewModel.load();
        viewModel.toggle(taskId);
        viewModel.toggle('01a29877-0000-7000-8000-000000000000');
        final result = await viewModel.assignSelected(colleagueUserId);
        expect((result as WriteRefused).status, 404);
        expect(viewModel.selected, {taskId});
      },
    );

    test(
      'plus de 100 tâches sélectionnées : refus local sans requête',
      () async {
        final s = _setup();
        final viewModel = TasksViewModel(s.service, s.lookup, agencyOrgId);
        await viewModel.load();
        for (var i = 0; i < 101; i++) {
          viewModel.toggle(
            '01a29877-0000-7000-8000-${i.toString().padLeft(12, '0')}',
          );
        }
        final before = s.api.calls.length;
        final result = await viewModel.completeSelected();
        expect(result, isA<WriteRefused>());
        expect(s.api.calls.length, before);
      },
    );

    test('terminer une tâche depuis la liste', () async {
      final s = _setup();
      final viewModel = TasksViewModel(s.service, s.lookup, agencyOrgId);
      await viewModel.load();
      final task = viewModel.state.dataOrNull!.firstWhere(
        (t) => t.id == taskId,
      );
      expect(await viewModel.complete(task), isA<WriteDone>());
      expect(
        s.api.calls.singleWhere((c) => c.method == 'POST').path,
        '$planning/tasks/$taskId/complete',
      );
    });

    test('membres assignables : seuls les actifs', () async {
      final s = _setup();
      final viewModel = TasksViewModel(s.service, s.lookup, agencyOrgId);
      final members = await viewModel.assignableMembers();
      expect(members.map((m) => m.userId), [selfUserId, colleagueUserId]);
    });
  });

  group('fiche tâche', () {
    test('terminer : POST puis fiche relue', () async {
      final s = _setup();
      final viewModel = TaskViewModel(s.service, agencyOrgId, taskId);
      await viewModel.load();
      expect(await viewModel.complete(), isA<WriteDone>());
      expect(
        s.api.calls.map((c) => '${c.method} ${c.path}').toList().sublist(1, 3),
        [
          'POST $planning/tasks/$taskId/complete',
          'GET $planning/tasks/$taskId',
        ],
      );
    });

    test(
      'déjà terminée ailleurs (409) : refus affiché et fiche relue',
      () async {
        final s = _setup();
        s.server.script['POST /planning/tasks/$taskId/complete'] = [
          apiProblem('agency/planning/problem_task_not_open', status: 409),
        ];
        final viewModel = TaskViewModel(s.service, agencyOrgId, taskId);
        await viewModel.load();
        final result = await viewModel.complete();
        expect((result as WriteRefused).status, 409);
        expect(s.api.calls.last.method, 'GET');
      },
    );

    test(
      'tâche terminée : le nom de la personne vient de la ressource',
      () async {
        final s = _setup();
        s.server.script['GET /planning/tasks/$taskId'] = [
          apiFixture('agency/planning/task_done'),
        ];
        final viewModel = TaskViewModel(s.service, agencyOrgId, taskId);
        await viewModel.load();
        expect(viewModel.state.dataOrNull!.doneByName, 'Agence Test');
      },
    );
  });

  group('formulaire de tâche', () {
    test(
      'création : le client_id est la clé d’idempotence, stable au renvoi',
      () async {
        final s = _setup();
        s.server.script['POST /planning/tasks'] = [networkFailure()];
        final viewModel = TaskFormViewModel(s.service, s.lookup, agencyOrgId);
        await viewModel.load();
        final first = await viewModel.save(_taskDraft);
        expect(first, isA<WriteRefused>());
        final second = await viewModel.save(_taskDraft);
        expect(second, isA<WriteDone>());
        final bodies = [
          for (final c in s.api.calls.where((c) => c.method == 'POST'))
            (c.body! as Map<String, Object?>)['client_id'],
        ];
        expect(bodies, hasLength(2));
        expect(bodies.first, bodies.last);
        expect(bodies.first, matches(RegExp(r'^[0-9a-f-]{36}$')));
      },
    );

    test(
      'après un refus définitif, une nouvelle demande a un nouveau client_id',
      () async {
        final s = _setup();
        s.server.script['POST /planning/tasks'] = [
          apiProblem('agency/planning/problem_task_validation', status: 422),
        ];
        final viewModel = TaskFormViewModel(s.service, s.lookup, agencyOrgId);
        await viewModel.load();
        final refused = await viewModel.save(_taskDraft);
        expect((refused as WriteRefused).fieldErrors.keys, [
          'title',
          'remind_days_before',
        ]);
        await viewModel.save(_taskDraft);
        final ids = [
          for (final c in s.api.calls.where((c) => c.method == 'POST'))
            (c.body! as Map<String, Object?>)['client_id'],
        ];
        expect(ids.first, isNot(ids.last));
      },
    );

    test('modification : PATCH avec la lock_version de la tâche lue', () async {
      final s = _setup();
      final task = PlanningTask.fromJson(
        fixtureData('task')['data']! as Map<String, Object?>,
      );
      final viewModel = TaskFormViewModel(
        s.service,
        s.lookup,
        agencyOrgId,
        initial: task,
      );
      await viewModel.load();
      await viewModel.save(_taskDraft);
      final patch = s.api.calls.singleWhere((c) => c.method == 'PATCH');
      expect(patch.path, '$planning/tasks/$taskId');
      expect((patch.body! as Map<String, Object?>)['lock_version'], 1);
    });

    test('version périmée (409) : message du serveur remonté', () async {
      final s = _setup();
      s.server.script['PATCH /planning/tasks/$taskId'] = [
        apiProblem('agency/planning/problem_version_conflict', status: 409),
      ];
      final task = PlanningTask.fromJson(
        fixtureData('task')['data']! as Map<String, Object?>,
      );
      final viewModel = TaskFormViewModel(
        s.service,
        s.lookup,
        agencyOrgId,
        initial: task,
      );
      await viewModel.load();
      final result = await viewModel.save(_taskDraft);
      expect((result as WriteRefused).status, 409);
      expect(result.message, contains('modifié'));
    });
  });

  group('événements', () {
    final draft = EventDraft(
      kind: EventKind.reminder,
      title: 'Rappel',
      startsOn: DateTime(2026, 12, 30),
      recurrence: Recurrence.none,
      attendees: const [],
    );

    test('fiche : noms des participants, du bien et du lot', () async {
      final s = _setup();
      s.server.script['GET /properties/01a24d16-88e2-70c7-8822-c3660b07f14c'] =
          [
            {
              'data': {
                ...(apiFixture('agency/properties')!
                            as Map<String, Object?>)['data']!
                        is List
                    ? ((apiFixture('agency/properties')!
                                      as Map<String, Object?>)['data']!
                                  as List<Object?>)
                              .first!
                          as Map<String, Object?>
                    : <String, Object?>{},
                'id': '01a24d16-88e2-70c7-8822-c3660b07f14c',
                'name': 'Résidence Le Roux',
              },
            },
          ];
      s.server.script['GET /units/01a24d16-88eb-73a3-a01e-8c727acc2c23'] = [
        {'data': (fixtureData('units')['data']! as List<Object?>).first},
      ];
      final viewModel = EventViewModel(
        s.service,
        s.lookup,
        agencyOrgId,
        eventId,
      );
      await viewModel.load();
      final detail = viewModel.state.dataOrNull!;
      expect(detail.attendees.single.label, 'Agence Test');
      expect(detail.propertyName, 'Résidence Le Roux');
      expect(detail.unitReference, 'LOT-49335');
    });

    test(
      'nom d’un lieu illisible : fiche affichée, nom indisponible',
      () async {
        final s = _setup();
        s
            .server
            .script['GET /properties/01a24d16-88e2-70c7-8822-c3660b07f14c'] = [
          problem(404, 'property_not_found', 'Bien introuvable.'),
        ];
        final viewModel = EventViewModel(
          s.service,
          s.lookup,
          agencyOrgId,
          eventId,
        );
        await viewModel.load();
        expect(viewModel.state, isA<Loaded<Object?>>());
        expect(viewModel.state.dataOrNull!.propertyName, isNull);
      },
    );

    test(
      'annuler : POST puis relecture ; deuxième annulation refusée (409)',
      () async {
        final s = _setup();
        final viewModel = EventViewModel(
          s.service,
          s.lookup,
          agencyOrgId,
          eventId,
        );
        await viewModel.load();
        expect(await viewModel.cancel(), isA<WriteDone>());
        s.server.script['POST /planning/events/$eventId/cancel'] = [
          apiProblem('agency/planning/problem_event_cancelled', status: 409),
        ];
        final again = await viewModel.cancel();
        expect((again as WriteRefused).status, 409);
      },
    );

    test('création : POST, sans lock_version', () async {
      final s = _setup();
      final viewModel = EventFormViewModel(s.service, s.lookup, agencyOrgId);
      await viewModel.load();
      expect(await viewModel.save(draft), isA<WriteDone>());
      final post = s.api.calls.singleWhere((c) => c.method == 'POST');
      expect(post.path, '$planning/events');
      expect(
        (post.body! as Map<String, Object?>).containsKey('lock_version'),
        isFalse,
      );
    });

    test('modification : PATCH de toute la série avec lock_version', () async {
      final s = _setup();
      final event = PlanningEvent.fromJson(
        fixtureData('event')['data']! as Map<String, Object?>,
      );
      final viewModel = EventFormViewModel(
        s.service,
        s.lookup,
        agencyOrgId,
        initial: event,
      );
      await viewModel.load();
      await viewModel.save(draft);
      final patch = s.api.calls.singleWhere((c) => c.method == 'PATCH');
      expect(patch.path, '$planning/events/$eventId');
      expect((patch.body! as Map<String, Object?>)['lock_version'], 1);
    });

    test('refus 422 : erreurs par champ remontées', () async {
      final s = _setup();
      s.server.script['POST /planning/events'] = [
        apiProblem('agency/planning/problem_event_validation', status: 422),
      ];
      final viewModel = EventFormViewModel(s.service, s.lookup, agencyOrgId);
      await viewModel.load();
      final result = await viewModel.save(draft);
      expect((result as WriteRefused).fieldErrors['recurrence_until'], [
        'Une fin de récurrence suppose un événement récurrent.',
      ]);
    });

    test('contacts de l’événement lus à l’ouverture du formulaire', () async {
      final s = _setup();
      final event = PlanningEvent.fromJson({
        ...(fixtureData('event')['data']! as Map<String, Object?>),
        'attendees': [
          {'user_id': null, 'party_id': '01a29876-e3c5-71b7-891e-e78f5775ff0a'},
        ],
      });
      s.server.script['GET /parties/01a29876-e3c5-71b7-891e-e78f5775ff0a'] = [
        {
          'data': {
            'id': '01a29876-e3c5-71b7-891e-e78f5775ff0a',
            'display_name': '[TEST] Plomberie D',
          },
        },
      ];
      final viewModel = EventFormViewModel(
        s.service,
        s.lookup,
        agencyOrgId,
        initial: event,
      );
      await viewModel.load();
      expect(viewModel.contactNames, {
        '01a29876-e3c5-71b7-891e-e78f5775ff0a': '[TEST] Plomberie D',
      });
      expect(const EventAttendee(partyId: 'x').toJson(), {'party_id': 'x'});
    });
  });
}
