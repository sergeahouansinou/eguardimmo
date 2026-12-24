import 'package:eguardimmo/features/agency/housekeeping/models/cleaning_draft.dart';
import 'package:eguardimmo/features/agency/housekeeping/models/housekeeping_enums.dart';
import 'package:eguardimmo/features/agency/housekeeping/models/housekeeping_room.dart';
import 'package:eguardimmo/features/agency/housekeeping/models/housekeeping_task.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'housekeeping_fixtures.dart';

List<CleaningTask> _tasks() =>
    hkList('tasks').map(CleaningTask.fromJson).toList();

CleaningTask _task(String id) => _tasks().singleWhere((t) => t.id == id);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('énumérations', () {
    test('clés du serveur lues, valeur inconnue refusée', () {
      expect(CleaningStatus.parse('in_progress'), CleaningStatus.inProgress);
      expect(CleaningType.parse('turndown'), CleaningType.turndown);
      expect(CleaningPriority.parse('urgent'), CleaningPriority.urgent);
      expect(RoomCondition.parse('out_of_service'), RoomCondition.outOfService);
      expect(() => CleaningStatus.parse('paused'), throwsFormatException);
      expect(() => CleaningType.parse('window'), throwsFormatException);
      expect(() => CleaningPriority.parse('critical'), throwsFormatException);
      expect(() => RoomCondition.parse('broken'), throwsFormatException);
    });

    test('terminé : terminé et inspecté seulement', () {
      expect(CleaningStatus.values.where((s) => s.isDone), [
        CleaningStatus.completed,
        CleaningStatus.inspected,
      ]);
    });

    test('libellés français', () {
      expect(CleaningStatus.pending.label, 'En attente');
      expect(CleaningType.departure.shortLabel, 'Départ');
      expect(CleaningPriority.normal.label, 'Normale');
      expect(RoomCondition.unavailable.label, 'Indisponible');
    });
  });

  group('tâche', () {
    test('liste : zones lues, checklist absente', () {
      final task = _task(pendingTaskId);
      expect(task.reference, 'HK-3FA201');
      expect(task.status, CleaningStatus.pending);
      expect(task.type, CleaningType.departure);
      expect(task.priority, CleaningPriority.high);
      expect(task.scheduledOn, DateTime(2026, 12, 22));
      expect(task.propertyId, propertyId);
      expect(task.propertyLabel, 'Hôtel du Parc · Lyon');
      expect(task.unitLabel, 'Chambre 2');
      expect(task.assignee!.userId, colleagueUserId);
      expect(task.assigneeLabel, 'Esther Sossoukpé');
      expect(task.notes, 'Client parti tôt, chambre à refaire.');
      expect(task.checklistDone, 0);
      expect(task.checklistTotal, 3);
      expect(task.items, isNull);
    });

    test('fiche : éléments de la checklist lus dans l’ordre', () {
      final task = CleaningTask.fromJson(hkData('task_in_progress'));
      expect(task.items!.map((i) => i.label), [
        'Aérer la chambre',
        'Changer les draps',
        'Nettoyer la salle de bain',
      ]);
      expect(task.items!.map((i) => i.done), [true, false, false]);
      expect(task.items!.first.id, firstItemId);
    });

    test('sans lot ni responsable : libellés par défaut', () {
      final task = _task(completedTaskId);
      expect(task.unitId, isNull);
      expect(task.unitLabel, 'Logement entier');
      expect(task.assignee, isNull);
      expect(task.assigneeLabel, 'Non assigné');
      expect(task.durationMinutes, 70);
    });

    test('tâche inspectée : inspecteur et horodatages', () {
      final task = _task(inspectedTaskId);
      expect(task.status, CleaningStatus.inspected);
      expect(task.inspectedAt, isNotNull);
      expect(task.durationMinutes, 40);
      expect(task.checklistTotal, 0);
      expect(task.checklistRatio, 0);
    });

    test('état ouvert et checklist modifiable', () {
      expect(_task(pendingTaskId).isOpen, isTrue);
      expect(_task(pendingTaskId).isChecklistEditable, isFalse);
      expect(_task(inProgressTaskId).isOpen, isTrue);
      expect(_task(inProgressTaskId).isChecklistEditable, isTrue);
      expect(_task(completedTaskId).isOpen, isFalse);
    });

    test('avancement de la checklist', () {
      expect(_task(inProgressTaskId).checklistRatio, closeTo(1 / 3, 1e-9));
      expect(_task(completedTaskId).checklistRatio, 1);
    });

    test('recherche : référence, lot, bien et responsable', () {
      final task = _task(pendingTaskId);
      expect(task.matches(''), isTrue);
      expect(task.matches('   '), isTrue);
      expect(task.matches('hk-3fa201'), isTrue);
      expect(task.matches('CHAMBRE 2'), isTrue);
      expect(task.matches('hôtel'), isTrue);
      expect(task.matches('esther'), isTrue);
      expect(task.matches('introuvable'), isFalse);
      expect(_task(completedTaskId).matches('non assigné'), isTrue);
      expect(_task(completedTaskId).matches('logement entier'), isTrue);
    });

    test('responsable : inactif et ancien membre signalés', () {
      const inactive = TaskAssignee(userId: 'u', name: 'Samson', active: false);
      const former = TaskAssignee(userId: 'u', active: false);
      const active = TaskAssignee(userId: 'u', name: 'Esther', active: true);
      expect(inactive.label, 'Samson (inactif)');
      expect(former.label, 'Ancien membre (inactif)');
      expect(active.label, 'Esther');
    });

    test('champ obligatoire absent : erreur de format', () {
      final json = {...hkList('tasks').first}..remove('reference');
      expect(() => CleaningTask.fromJson(json), throwsFormatException);
    });

    test('statut inconnu : erreur de format, pas de valeur par défaut', () {
      final json = {...hkList('tasks').first, 'status': 'paused'};
      expect(() => CleaningTask.fromJson(json), throwsFormatException);
    });
  });

  group('chambre', () {
    final rooms = hkList('rooms').map(CleaningRoom.fromJson).toList();

    test('chambres lues avec leur condition', () {
      expect(rooms.map((r) => r.name), ['Chambre 2', 'Chambre 5', 'Chambre 7']);
      expect(rooms.map((r) => r.condition), [
        RoomCondition.dirty,
        RoomCondition.clean,
        RoomCondition.outOfService,
      ]);
      expect(rooms.first.propertyName, 'Hôtel du Parc');
    });

    test('sous-titre : la note prime, puis le dernier nettoyage', () {
      expect(rooms[0].subtitle, 'Fuite au robinet signalée');
      expect(
        rooms[1].subtitle,
        matches(RegExp(r'^Nettoyé : 21/12 \d\d:\d\d$')),
      );
      expect(rooms[2].subtitle, isNull);
    });
  });

  group('bilan', () {
    final stats = CleaningStats.fromJson(hkData('stats'));

    test('compteurs lus', () {
      expect(stats.date, DateTime(2026, 12, 22));
      expect(stats.total, 4);
      expect(stats.done, 2);
      expect(stats.completionRate, 50);
      expect(stats.doneVersusPreviousDay, 1);
      expect(stats.averageDurationMinutes, 50);
    });

    test('répartition par statut et par type', () {
      expect(stats.countOf(CleaningStatus.inProgress), 1);
      expect(stats.byType[CleaningType.departure], 2);
      expect(stats.maxTypeCount, 2);
    });

    test('durée moyenne absente : null', () {
      final data = {...hkData('stats'), 'average_duration_minutes': null};
      expect(CleaningStats.fromJson(data).averageDurationMinutes, isNull);
    });
  });

  group('brouillon', () {
    test('corps minimal : champs facultatifs omis', () {
      final draft = CleaningDraft(
        propertyId: propertyId,
        type: CleaningType.stay,
        priority: CleaningPriority.low,
        scheduledOn: DateTime(2026, 12, 24),
      );
      expect(draft.toJson(), {
        'property_id': propertyId,
        'cleaning_type': 'stay',
        'priority': 'low',
        'scheduled_on': '2026-12-24',
      });
    });

    test('corps complet : lot, responsable, checklist, notes rognées', () {
      final draft = CleaningDraft(
        propertyId: propertyId,
        unitId: 'u1',
        type: CleaningType.deep,
        priority: CleaningPriority.urgent,
        scheduledOn: DateTime(2026, 12, 24),
        assigneeUserId: colleagueUserId,
        items: const ['Aérer', 'Sols'],
        notes: '  Clés à la loge  ',
      );
      expect(draft.toJson(), {
        'property_id': propertyId,
        'unit_id': 'u1',
        'cleaning_type': 'deep',
        'priority': 'urgent',
        'scheduled_on': '2026-12-24',
        'assignee_user_id': colleagueUserId,
        'items': ['Aérer', 'Sols'],
        'notes': 'Clés à la loge',
      });
    });

    test('notes blanches : omises', () {
      final draft = CleaningDraft(
        propertyId: propertyId,
        type: CleaningType.stay,
        priority: CleaningPriority.low,
        scheduledOn: DateTime(2026, 12, 24),
        notes: '   ',
      );
      expect(draft.toJson().containsKey('notes'), isFalse);
    });
  });
}
