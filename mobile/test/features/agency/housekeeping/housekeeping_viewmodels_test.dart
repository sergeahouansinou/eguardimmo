import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/housekeeping/models/housekeeping_enums.dart';
import 'package:eguardimmo/features/agency/housekeeping/models/housekeeping_task.dart';
import 'package:eguardimmo/features/agency/housekeeping/services/housekeeping_lookup_service.dart';
import 'package:eguardimmo/features/agency/housekeeping/services/housekeeping_service.dart';
import 'package:eguardimmo/features/agency/housekeeping/viewmodels/cleaning_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/housekeeping/viewmodels/cleaning_task_viewmodel.dart';
import 'package:eguardimmo/features/agency/housekeeping/viewmodels/housekeeping_overview_viewmodel.dart';
import 'package:eguardimmo/features/agency/shared/lookup_models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'housekeeping_api.dart';
import 'housekeeping_fixtures.dart';

class _Setup(
  final HousekeepingApi server,
  final FakeApiClient api,
  final HousekeepingService service,
  final HousekeepingLookupService lookup,
) {}

_Setup _setup() {
  final server = HousekeepingApi();
  final api = FakeApiClient(server.call);
  return _Setup(
    server,
    api,
    HousekeepingService(api),
    HousekeepingLookupService(api),
  );
}

const _property = PropertyOption(
  id: propertyId,
  name: 'Hôtel du Parc',
  city: 'Lyon',
);

void main() {
  group('vue d’ensemble', () {
    HousekeepingOverviewViewModel overview(_Setup s) =>
        HousekeepingOverviewViewModel(s.service, agencyOrgId);

    test('tâches, chambres et bilan lus ensemble', () async {
      final s = _setup();
      final viewModel = overview(s);
      await viewModel.load();
      final data = viewModel.state.dataOrNull!;
      expect(data.tasks, hasLength(4));
      expect(data.rooms, hasLength(3));
      expect(data.stats.total, 4);
      expect(data.roomCount(RoomCondition.dirty), 1);
      expect(data.roomCount(RoomCondition.unavailable), 0);
      expect(s.api.calls.map((c) => c.path).toSet(), {
        '$housekeeping/tasks',
        '$housekeeping/rooms',
        '$housekeeping/stats',
      });
    });

    test('une lecture en échec : message, pas de ParallelWaitError', () async {
      final s = _setup();
      s.server.script['GET /housekeeping/rooms'] = [networkFailure()];
      final viewModel = overview(s);
      await viewModel.load();
      final state = viewModel.state;
      expect(state, isA<Failed<CleaningOverview>>());
      expect((state as Failed<CleaningOverview>).message, isNotEmpty);
    });

    test('onglet par défaut : tâches ; changement sans relecture', () async {
      final s = _setup();
      final viewModel = overview(s);
      await viewModel.load();
      s.api.calls.clear();
      expect(viewModel.tab, HousekeepingTab.tasks);
      viewModel.selectTab(HousekeepingTab.rooms);
      expect(viewModel.tab, HousekeepingTab.rooms);
      expect(s.api.calls, isEmpty);
    });

    test('filtre de statut : relit les tâches avec le statut', () async {
      final s = _setup();
      final viewModel = overview(s);
      await viewModel.load();
      s.api.calls.clear();
      await viewModel.selectStatus(CleaningStatus.completed);
      expect(viewModel.status, CleaningStatus.completed);
      final call = s.api.calls.singleWhere(
        (c) => c.path == '$housekeeping/tasks',
      );
      expect(call.query!['status'], 'completed');
      expect(viewModel.state.dataOrNull!.tasks.map((t) => t.reference), [
        'HK-3FA203',
      ]);
    });

    test('même statut : aucune requête', () async {
      final s = _setup();
      final viewModel = overview(s);
      await viewModel.load();
      s.api.calls.clear();
      await viewModel.selectStatus(null);
      expect(s.api.calls, isEmpty);
    });

    test('recherche : filtre les tâches sans relire', () async {
      final s = _setup();
      final viewModel = overview(s);
      await viewModel.load();
      final data = viewModel.state.dataOrNull!;
      s.api.calls.clear();
      viewModel.setSearch('chambre 5');
      expect(viewModel.visibleTasks(data).map((t) => t.reference), [
        'HK-3FA202',
      ]);
      viewModel.setSearch('');
      expect(viewModel.visibleTasks(data), hasLength(4));
      expect(s.api.calls, isEmpty);
    });

    test('filtre des chambres : bascule sur la même condition', () async {
      final s = _setup();
      final viewModel = overview(s);
      await viewModel.load();
      final data = viewModel.state.dataOrNull!;
      viewModel.toggleRoomFilter(RoomCondition.dirty);
      expect(viewModel.visibleRooms(data).map((r) => r.name), ['Chambre 2']);
      viewModel.toggleRoomFilter(RoomCondition.dirty);
      expect(viewModel.roomFilter, isNull);
      expect(viewModel.visibleRooms(data), hasLength(3));
    });

    test('assignation automatique : écriture puis relecture', () async {
      final s = _setup();
      final viewModel = overview(s);
      await viewModel.load();
      s.api.calls.clear();
      final result = await viewModel.autoAssign();
      expect(result, isA<WriteDone>());
      expect(viewModel.lastAssigned, 3);
      expect(s.api.calls.first.method, 'POST');
      expect(s.api.calls.first.path, '$housekeeping/tasks/auto-assign');
      expect(s.api.calls.where((c) => c.method == 'GET'), isNotEmpty);
    });

    test(
      'assignation automatique refusée : message, pas de relecture',
      () async {
        final s = _setup();
        s.server.script['POST /housekeeping/tasks/auto-assign'] = [
          networkFailure(),
        ];
        final viewModel = overview(s);
        await viewModel.load();
        s.api.calls.clear();
        final result = await viewModel.autoAssign();
        expect(result, isA<WriteRefused>());
        expect(s.api.calls, hasLength(1));
      },
    );
  });

  group('fiche d’une tâche', () {
    CleaningTaskViewModel task(_Setup s, String id) =>
        CleaningTaskViewModel(s.service, agencyOrgId, id);

    test('lecture avec checklist', () async {
      final s = _setup();
      final viewModel = task(s, inProgressTaskId);
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.items, hasLength(3));
    });

    test(
      'démarrer : la tâche renvoyée remplace la fiche, sans relecture',
      () async {
        final s = _setup();
        final viewModel = task(s, pendingTaskId);
        await viewModel.load();
        s.api.calls.clear();
        final result = await viewModel.perform(TaskAction.start);
        expect(result, isA<WriteDone>());
        expect(viewModel.state.dataOrNull!.status, CleaningStatus.inProgress);
        expect(s.api.calls.map((c) => c.method), ['POST']);
      },
    );

    test('chaque action vise sa route', () async {
      for (final action in TaskAction.values) {
        final s = _setup();
        final viewModel = task(s, pendingTaskId);
        await viewModel.load();
        s.api.calls.clear();
        await viewModel.perform(action);
        expect(
          s.api.calls.single.path,
          '$housekeeping/tasks/$pendingTaskId/${action.path}',
        );
      }
    });

    test('cocher un élément : PATCH de l’état inverse', () async {
      final s = _setup();
      final viewModel = task(s, inProgressTaskId);
      await viewModel.load();
      final second = viewModel.state.dataOrNull!.items![1];
      s.api.calls.clear();
      final result = await viewModel.toggleItem(second);
      expect(result, isA<WriteDone>());
      expect(s.api.calls.single.body, {'done': true});
      expect(viewModel.state.dataOrNull!.checklistDone, 2);
    });

    test('décocher : envoie done=false', () async {
      final s = _setup();
      final viewModel = task(s, inProgressTaskId);
      await viewModel.load();
      final first = viewModel.state.dataOrNull!.items!.first;
      s.api.calls.clear();
      await viewModel.toggleItem(first);
      expect(s.api.calls.single.body, {'done': false});
    });

    test('409 : refus et fiche relue depuis le serveur', () async {
      final s = _setup();
      s.server.script['POST /housekeeping/tasks/$pendingTaskId/start'] = [
        apiProblem(
          'agency/housekeeping/problem_invalid_transition',
          status: 409,
        ),
      ];
      final viewModel = task(s, pendingTaskId);
      await viewModel.load();
      s.api.calls.clear();
      final result = await viewModel.perform(TaskAction.start);
      expect(result, isA<WriteRefused>());
      expect(
        (result as WriteRefused).message,
        'Le statut actuel de cette tâche ne permet pas cette action : rechargez-la.',
      );
      expect(s.api.calls.map((c) => c.method), ['POST', 'GET']);
    });

    test('checklist verrouillée (422) : refus sans relecture', () async {
      final s = _setup();
      s
          .server
          .script['PATCH /housekeeping/tasks/$pendingTaskId/items/$firstItemId'] = [
        apiProblem('agency/housekeeping/problem_checklist_locked', status: 422),
      ];
      final viewModel = task(s, pendingTaskId);
      await viewModel.load();
      s.api.calls.clear();
      final result = await viewModel.toggleItem(
        const ChecklistItem(id: firstItemId, label: 'Aérer', done: false),
      );
      expect(result, isA<WriteRefused>());
      expect(s.api.calls, hasLength(1));
    });

    test('tâche introuvable : échec avec le message du serveur', () async {
      final s = _setup();
      s.server.script['GET /housekeeping/tasks/$pendingTaskId'] = [
        apiProblem('agency/housekeeping/problem_task_not_found', status: 404),
      ];
      final viewModel = task(s, pendingTaskId);
      await viewModel.load();
      final state = viewModel.state as Failed<CleaningTask>;
      expect(
        state.message,
        'Cette tâche de ménage n\'existe pas dans votre organisation.',
      );
    });
  });

  group('formulaire', () {
    CleaningFormViewModel form(_Setup s) => CleaningFormViewModel(
      s.service,
      s.lookup,
      AppClock(read: () => monday),
      agencyOrgId,
    );

    test('choix : biens et responsables sans comptable ni invité', () async {
      final s = _setup();
      final viewModel = form(s);
      await viewModel.load();
      final lookups = viewModel.state.dataOrNull!;
      expect(lookups.properties.map((p) => p.name), contains('Résidence Roy'));
      expect(lookups.assignees.map((m) => m.name), [
        'Agence Test',
        'Esther Sossoukpé',
      ]);
    });

    test(
      'valeurs par défaut : date de demain, départ, priorité normale',
      () async {
        final s = _setup();
        final viewModel = form(s);
        expect(viewModel.date, '22/12/2026');
        expect(viewModel.type, CleaningType.departure);
        expect(viewModel.priority, CleaningPriority.normal);
        expect(viewModel.missingCount, 1);
      },
    );

    test('erreurs invisibles avant la première tentative', () async {
      final viewModel = form(_setup());
      expect(viewModel.propertyError, isNull);
      expect(viewModel.dateError, isNull);
    });

    test('date : invalide, passée, trop lointaine, valide', () async {
      final viewModel = form(_setup());
      viewModel.setDate('31/02/2027');
      expect(viewModel.dateError, CleaningFormViewModel.dateInvalid);
      viewModel.setDate('20/12/2026');
      expect(viewModel.dateError, CleaningFormViewModel.datePast);
      viewModel.setDate('21/12/2026');
      expect(viewModel.dateError, isNull);
      viewModel.setDate('21/12/2027');
      expect(viewModel.dateError, isNull);
      viewModel.setDate('22/12/2027');
      expect(viewModel.dateError, CleaningFormViewModel.dateTooFar);
    });

    test('soumission sans bien : refus local, aucun appel', () async {
      final s = _setup();
      final viewModel = form(s);
      final result = await viewModel.submit();
      expect(result, isNull);
      expect(viewModel.propertyError, CleaningFormViewModel.propertyRequired);
      expect(s.api.calls, isEmpty);
    });

    test('choisir un bien charge ses lots et vide le lot choisi', () async {
      final s = _setup();
      final viewModel = form(s);
      await viewModel.selectProperty(_property);
      expect(viewModel.property!.id, propertyId);
      expect(viewModel.units, hasLength(1));
      viewModel.selectUnit(viewModel.units.first);
      expect(viewModel.unit, isNotNull);
      await viewModel.selectProperty(null);
      expect(viewModel.unit, isNull);
      expect(viewModel.units, isEmpty);
    });

    test('lots illisibles : message, bien conservé', () async {
      final s = _setup();
      s.server.script['GET /units'] = [networkFailure()];
      final viewModel = form(s);
      await viewModel.selectProperty(_property);
      expect(viewModel.unitsError, 'Lots indisponibles. Réessayez.');
      expect(viewModel.property, isNotNull);
    });

    test('envoi : corps complet, client_id = clé d’idempotence', () async {
      final s = _setup();
      final viewModel = form(s);
      await viewModel.load();
      await viewModel.selectProperty(_property);
      viewModel.setType(CleaningType.deep);
      viewModel.setPriority(CleaningPriority.urgent);
      viewModel.setDate('24/12/2026');
      viewModel.setAssignee(viewModel.state.dataOrNull!.assignees.last);
      viewModel.addItem();
      viewModel.setItem(0, '  Aérer  ');
      viewModel.addItem();
      viewModel.setNotes('Clés à la loge');
      s.api.calls.clear();
      final result = await viewModel.submit();
      expect(result, isA<WriteDone>());
      final body = s.api.calls.single.body! as Map<String, Object?>;
      expect(s.api.calls.single.path, '$housekeeping/tasks');
      expect(body, {
        'property_id': propertyId,
        'cleaning_type': 'deep',
        'priority': 'urgent',
        'scheduled_on': '2026-12-24',
        'assignee_user_id': colleagueUserId,
        'items': ['Aérer'],
        'notes': 'Clés à la loge',
        'client_id': body['client_id'],
      });
      expect(body['client_id'], isA<String>());
    });

    test('renvoi après une panne réseau : même client_id', () async {
      final s = _setup();
      s.server.script['POST /housekeeping/tasks'] = [networkFailure()];
      final viewModel = form(s);
      await viewModel.selectProperty(_property);
      s.api.calls.clear();
      expect(await viewModel.submit(), isA<WriteRefused>());
      expect(await viewModel.submit(), isA<WriteDone>());
      final ids = [
        for (final call in s.api.calls.where((c) => c.method == 'POST'))
          (call.body! as Map<String, Object?>)['client_id'],
      ];
      expect(ids, hasLength(2));
      expect(ids.first, ids.last);
    });

    test('refus définitif du serveur : message conservé', () async {
      final s = _setup();
      s.server.script['POST /housekeeping/tasks'] = [
        apiProblem('agency/housekeeping/problem_assignee_invalid', status: 422),
      ];
      final viewModel = form(s);
      await viewModel.selectProperty(_property);
      final result = await viewModel.submit();
      expect(result, isA<WriteRefused>());
      expect(
        (result! as WriteRefused).message,
        'Le responsable doit être un membre actif de votre organisation, hors comptable.',
      );
    });

    test('« Refaire » : reprend bien, lot, type et responsable', () async {
      final s = _setup();
      final viewModel = form(s);
      await viewModel.load();
      final message = await viewModel.repeatLast();
      expect(message, isNull);
      expect(viewModel.expressMessage, CleaningFormViewModel.repeatMessage);
      expect(viewModel.property!.name, 'Hôtel du Parc');
      expect(viewModel.type, CleaningType.departure);
      expect(viewModel.date, '22/12/2026');
      expect(viewModel.assignee!.userId, colleagueUserId);
      expect(viewModel.unit!.reference, 'Chambre 2');
    });

    test('« Refaire » sans tâche : message, rien de modifié', () async {
      final s = _setup();
      s.server.script['GET /housekeeping/tasks?per_page=1'] = [
        apiFixture('agency/housekeeping/tasks_empty'),
      ];
      final viewModel = form(s);
      await viewModel.load();
      expect(
        await viewModel.repeatLast(),
        CleaningFormViewModel.noTaskToRepeat,
      );
      expect(viewModel.property, isNull);
      expect(viewModel.expressMessage, isNull);
    });

    test('« Refaire » avant le chargement des choix : ignoré', () async {
      final s = _setup();
      final viewModel = form(s);
      expect(await viewModel.repeatLast(), isNull);
      expect(s.api.calls, isEmpty);
    });

    test('annuler « Refaire » : valeurs précédentes rétablies', () async {
      final s = _setup();
      final viewModel = form(s);
      await viewModel.load();
      viewModel.setType(CleaningType.deep);
      await viewModel.repeatLast();
      viewModel.undoExpress();
      expect(viewModel.type, CleaningType.deep);
      expect(viewModel.property, isNull);
      expect(viewModel.expressMessage, isNull);
    });

    test('checklist : ajout, saisie, retrait', () async {
      final viewModel = form(_setup());
      viewModel.addItem();
      viewModel.addItem();
      viewModel.setItem(1, 'Sols');
      expect(viewModel.items, ['', 'Sols']);
      viewModel.removeItem(0);
      expect(viewModel.items, ['Sols']);
    });
  });
}
