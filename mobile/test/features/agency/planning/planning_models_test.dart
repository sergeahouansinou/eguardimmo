import 'package:eguardimmo/features/agency/planning/models/agenda_period.dart';
import 'package:eguardimmo/features/agency/planning/models/intervention_visit.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_enums.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_event.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_member.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_task.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/api_fixtures.dart';
import 'planning_fixtures.dart';

List<Map<String, Object?>> _list(String name) =>
    (fixtureData(name)['data']! as List<Object?>).cast<Map<String, Object?>>();

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('événement', () {
    test('rendez-vous récurrent : toutes les zones lues', () {
      final event = PlanningEvent.fromJson(
        apiObject('agency/planning/event')['data']! as Map<String, Object?>,
      );
      expect(event.id, eventId);
      expect(event.kind, EventKind.appointment);
      expect(event.startTime, '10:30');
      expect(event.allDay, isFalse);
      expect(event.recurrence, Recurrence.weekly);
      expect(event.recurrenceUntil, DateTime(2027, 1, 20));
      expect(event.reminderOffsetMinutes, 60);
      expect(event.attendees.single.userId, selfUserId);
      expect(event.attendees.single.partyId, isNull);
      expect(event.lockVersion, 1);
      expect(event.isCancelled, isFalse);
      expect(event.isRecurring, isTrue);
    });

    test('journée entière : pas d’heure, pas de fuseau', () {
      final event = PlanningEvent.fromJson(
        fixtureData('event_all_day')['data']! as Map<String, Object?>,
      );
      expect(event.allDay, isTrue);
      expect(event.startTime, isNull);
      expect(event.kind, EventKind.deadline);
      expect(event.recurrence, Recurrence.none);
    });

    test('événement annulé', () {
      final event = PlanningEvent.fromJson(
        fixtureData('event_cancelled')['data']! as Map<String, Object?>,
      );
      expect(event.isCancelled, isTrue);
    });

    test('type inconnu : erreur de format', () {
      final json = {
        ...(fixtureData('event')['data']! as Map<String, Object?>),
        'kind': 'meeting',
      };
      expect(() => PlanningEvent.fromJson(json), throwsFormatException);
    });

    test('occurrences : lieu, participants nommés, heure UTC', () {
      final occurrences = _list('occurrences')
          .map(EventOccurrence.fromJson)
          .toList();
      expect(occurrences, hasLength(3));
      final first = occurrences.first;
      expect(first.occurrenceOn, DateTime(2026, 12, 23));
      expect(first.placeLabel, 'Résidence Le Roux · LOT-49335');
      expect(first.attendees.single.name, 'Agence Test');
      expect(first.startsAt, DateTime.utc(2026, 12, 23, 9, 30));
      expect(occurrences[1].allDay, isTrue);
      expect(occurrences[1].placeLabel, isEmpty);
    });

    test('heure mal formée : erreur de format', () {
      final json = {..._list('occurrences').first, 'start_time': '10h30'};
      expect(() => EventOccurrence.fromJson(json), throwsFormatException);
    });
  });

  group('tâche', () {
    test('tâche ouverte assignée, rattachée à un lot', () {
      final task = PlanningTask.fromJson(
        fixtureData('task')['data']! as Map<String, Object?>,
      );
      expect(task.id, taskId);
      expect(task.status, TaskStatus.open);
      expect(task.priority, TaskPriority.urgent);
      expect(task.remindDaysBefore, 2);
      expect(task.assigneeName, 'Agence Test');
      expect(task.hasInactiveAssignee, isFalse);
      expect(task.placeLabel, 'Résidence Le Roux · LOT-49335');
      expect(task.lockVersion, 1);
    });

    test('tâche terminée : clôture lue', () {
      final task = PlanningTask.fromJson(
        fixtureData('task_done')['data']! as Map<String, Object?>,
      );
      expect(task.status, TaskStatus.done);
      expect(task.doneAt, isNotNull);
      expect(task.doneByUserId, selfUserId);
      expect(task.lockVersion, 2);
    });

    test('tâche annulée', () {
      final task = PlanningTask.fromJson(
        fixtureData('task_cancelled')['data']! as Map<String, Object?>,
      );
      expect(task.status, TaskStatus.cancelled);
      expect(task.isOpen, isFalse);
    });

    test('responsable inactif signalé', () {
      final json = {
        ...(fixtureData('task')['data']! as Map<String, Object?>),
        'assignee_active': false,
      };
      expect(PlanningTask.fromJson(json).hasInactiveAssignee, isTrue);
    });

    test('jours de retard : seulement pour une tâche ouverte échue', () {
      final open = PlanningTask.fromJson(
        fixtureData('task')['data']! as Map<String, Object?>,
      );
      expect(open.daysLate(DateTime(2026, 12, 22, 23)), 0);
      expect(open.daysLate(DateTime(2026, 12, 25, 8)), 3);
      final done = PlanningTask.fromJson(
        fixtureData('task_done')['data']! as Map<String, Object?>,
      );
      expect(done.daysLate(DateTime(2027, 3, 1)), 0);
    });

    test('statut ou priorité inconnus : erreur de format', () {
      final base = fixtureData('task')['data']! as Map<String, Object?>;
      expect(
        () => PlanningTask.fromJson({...base, 'status': 'paused'}),
        throwsFormatException,
      );
      expect(
        () => PlanningTask.fromJson({...base, 'priority': 'critical'}),
        throwsFormatException,
      );
    });

    test('filtres de la liste : ordre et libellés', () {
      expect(TaskFilter.values.map((f) => f.key), [
        'all',
        'open',
        'overdue',
        'done',
        'cancelled',
      ]);
      expect(TaskFilter.values.map((f) => f.label), [
        'Toutes',
        'Ouvertes',
        'En retard',
        'Terminées',
        'Annulées',
      ]);
    });

    test('liste : quatre tâches lues, annulée comprise', () {
      final tasks = _list('tasks').map(PlanningTask.fromJson).toList();
      expect(tasks.map((t) => t.status), [
        TaskStatus.open,
        TaskStatus.open,
        TaskStatus.done,
        TaskStatus.cancelled,
      ]);
      expect(tasks.map((t) => t.id), [
        taskId,
        overdueTaskId,
        doneTaskId,
        cancelledTaskId,
      ]);
    });

    test('noms et rôle lus dans les objets de la ressource', () {
      final done = PlanningTask.fromJson(
        fixtureData('task_done')['data']! as Map<String, Object?>,
      );
      expect(done.assigneeRole, 'owner');
      expect(done.createdByName, 'Agence Test');
      expect(done.doneByName, 'Agence Test');
      expect(done.createdAt, DateTime.utc(2026, 12, 21, 11, 40, 12));
    });

    test('sans responsable : libellé « Non assignée », pas de rôle', () {
      final task = PlanningTask.fromJson(
        fixtureData('task_unassigned_overdue')['data']! as Map<String, Object?>,
      );
      expect(task.assigneeLabel, 'Non assignée');
      expect(task.assigneeRole, isNull);
      expect(task.doneByName, isNull);
      expect(task.isOverdue, isTrue);
    });

    test('libellé du responsable : inactif ou ancien membre', () {
      final base = fixtureData('task')['data']! as Map<String, Object?>;
      final inactive = PlanningTask.fromJson({
        ...base,
        'assignee_active': false,
      });
      expect(inactive.assigneeLabel, 'Agence Test (inactif)');
      final gone = PlanningTask.fromJson({
        ...base,
        'assignee': {'user_id': selfUserId, 'name': null, 'role': null},
        'assignee_active': false,
      });
      expect(gone.assigneeLabel, 'Ancien membre (inactif)');
    });

    test('tâche rattachée à un bail : locataires listés', () {
      final task = PlanningTask.fromJson({
        ...(fixtureData('task')['data']! as Map<String, Object?>),
        'lease_id': '01a29877-0000-7000-8000-00000000aaaa',
        'tenants': [
          {
            'id': '01a29877-0000-7000-8000-00000000bbb1',
            'name': 'Émilie Garnier',
          },
          {
            'id': '01a29877-0000-7000-8000-00000000bbb2',
            'name': 'Paul Garnier',
          },
        ],
      });
      expect(task.tenantsLabel, 'Émilie Garnier, Paul Garnier');
    });
  });

  group('membres', () {
    test('seuls les membres actifs avec identifiant sont assignables', () {
      final members = _list('members').map(PlanningMember.fromJson).toList();
      expect(members.map((m) => m.name), [
        'Agence Test',
        'Esther Sossoukpé',
        'Samson Kadja',
      ]);
      expect(members.map((m) => m.isAssignable), [true, true, false]);
      expect(members.first.isSelf, isTrue);
      expect(members.first.roleLabel, 'Propriétaire');
    });

    test('statut inconnu : erreur de format', () {
      final json = {..._list('members').first, 'status': 'banned'};
      expect(() => PlanningMember.fromJson(json), throwsFormatException);
    });
  });

  group('visites d’intervention', () {
    test('visites lues avec le prestataire et le lieu de l’intervention', () {
      final visits = [
        for (final json in _list('interventions_visits'))
          ...InterventionVisit.fromIntervention(json),
      ];
      expect(visits, hasLength(5));
      final first = visits.first;
      expect(first.reference, 'INT-2026-0011');
      expect(first.supplierName, 'Plomberie Martin & Fils');
      expect(first.location, 'Résidence Roy · LOT-28755');
      expect(first.day, DateTime(2026, 12, 23));
      expect(first.slot, DaySlot.morning);
      expect(first.status, VisitStatus.confirmed);
      expect(visits[1].isCancelled, isTrue);
    });

    test('créneau inconnu : erreur de format', () {
      final json = _list('interventions_visits').first;
      final broken = {
        ...json,
        'visits': [
          {
            'id': 'v',
            'scheduled_on': '2026-12-23',
            'slot': 'night',
            'status': 'confirmed',
          },
        ],
      };
      expect(
        () => InterventionVisit.fromIntervention(broken),
        throwsFormatException,
      );
    });
  });

  group('période et créneaux', () {
    test('la semaine commence le lundi et dure sept jours', () {
      final period = AgendaPeriod.around(
        AgendaScope.week,
        DateTime(2026, 12, 24),
      );
      expect(period.from, DateTime(2026, 12, 21));
      expect(period.to, DateTime(2026, 12, 28));
      expect(period.days, hasLength(7));
      expect(period.label, '21 au 27 déc. 2026');
    });

    test('le mois est semi-ouvert et passe l’année', () {
      final period = AgendaPeriod.around(
        AgendaScope.month,
        DateTime(2026, 12, 15),
      );
      expect(period.from, DateTime(2026, 12));
      expect(period.to, DateTime(2027));
      expect(period.shifted(1).from, DateTime(2027));
      expect(period.shifted(-1).from, DateTime(2026, 11));
      expect(period.label, 'Décembre 2026');
    });

    test('le jour couvre [jour, lendemain[', () {
      final period = AgendaPeriod.around(
        AgendaScope.day,
        DateTime(2026, 12, 31, 18),
      );
      expect(period.to, DateTime(2027));
      expect(period.contains(DateTime(2026, 12, 31)), isTrue);
      expect(period.contains(DateTime(2027)), isFalse);
      expect(period.label, 'Jeudi 31 décembre 2026');
    });

    test('créneaux : matin avant midi, après-midi avant 18 h, soirée', () {
      expect(DaySlot.ofHour(11), DaySlot.morning);
      expect(DaySlot.ofHour(12), DaySlot.afternoon);
      expect(DaySlot.ofHour(17), DaySlot.afternoon);
      expect(DaySlot.ofHour(18), DaySlot.evening);
    });
  });
}
