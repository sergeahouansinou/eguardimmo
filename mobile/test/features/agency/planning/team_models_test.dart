import 'package:eguardimmo/features/agency/planning/models/planning_event.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_task.dart';
import 'package:eguardimmo/features/agency/planning/models/team_assignment.dart';
import 'package:eguardimmo/features/agency/planning/models/team_enums.dart';
import 'package:eguardimmo/features/agency/planning/models/team_person.dart';
import 'package:eguardimmo/features/agency/planning/models/team_service.dart';
import 'package:eguardimmo/features/agency/planning/models/team_stats.dart';
import 'package:eguardimmo/features/agency/planning/models/team_unavailability.dart';
import 'package:eguardimmo/features/agency/planning/models/team_week.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/api_fixtures.dart';
import 'planning_fixtures.dart';

Map<String, Object?> _data(String name) =>
    apiObject('agency/planning/$name')['data']! as Map<String, Object?>;

List<Map<String, Object?>> _list(String name) =>
    (apiObject('agency/planning/$name')['data']! as List<Object?>)
        .cast<Map<String, Object?>>();

TeamService _serviceWith(List<Object?> days) => TeamService.fromJson({
  ..._data('team_service_published'),
  'recurrence_days': days,
});

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('personne', () {
    test('membre actif : nom et initiales', () {
      final person = TeamPerson.fromJson({
        'user_id': selfUserId,
        'name': 'Esther Sossoukpé',
        'active': true,
      });
      expect(person.label, 'Esther Sossoukpé');
      expect(person.initials, 'ES');
    });

    test('sans nom : ancien membre', () {
      final person = TeamPerson.fromJson({
        'user_id': selfUserId,
        'name': null,
        'active': false,
      });
      expect(person.label, 'Ancien membre');
      expect(person.initials, '?');
      expect(person.active, isFalse);
    });
  });

  group('service', () {
    test('service publié : toutes les zones lues', () {
      final service = TeamService.fromJson(_data('team_service_published'));
      expect(service.id, serviceId);
      expect(service.reference, 'SRV-0001');
      expect(service.name, 'Service du matin');
      expect(service.type, ServiceType.morning);
      expect(service.status, ServiceStatus.published);
      expect(service.hours, '07:00 - 15:00');
      expect(service.color, '#7FB8C7');
      expect(service.recurrenceDays, [1, 2, 3, 4, 5]);
      expect(service.isRecurring, isTrue);
      expect(service.isPublished, isTrue);
      expect(service.isDraft, isFalse);
      expect(service.assignmentsCount, 2);
      expect(service.description, 'Accueil et état des lieux du matin.');
      expect(service.createdBy.label, 'Agence Test');
      expect(service.publishedAt, DateTime.utc(2026, 12, 21, 9, 20));
    });

    test('brouillon ponctuel : pas de récurrence ni de publication', () {
      final service = TeamService.fromJson(_data('team_service_draft'));
      expect(service.isDraft, isTrue);
      expect(service.isRecurring, isFalse);
      expect(service.publishedAt, isNull);
      expect(service.description, isNull);
      expect(service.recurrenceLabel, 'Ponctuel');
    });

    test('libellés de récurrence', () {
      expect(_serviceWith([1, 2, 3, 4, 5]).recurrenceLabel, 'Lun – Ven');
      expect(_serviceWith([6, 7]).recurrenceLabel, 'Sam – Dim');
      expect(_serviceWith([1, 3, 5]).recurrenceLabel, 'Lun, Mer, Ven');
      expect(_serviceWith([2]).recurrenceLabel, 'Mar');
      expect(
        _serviceWith([1, 2, 3, 4, 5, 6, 7]).recurrenceLabel,
        'Tous les jours',
      );
      expect(_serviceWith([5, 3, 4]).recurrenceLabel, 'Mer – Ven');
    });

    test('jour hors 1 à 7, type ou statut inconnus : erreur de format', () {
      expect(() => _serviceWith([0]), throwsFormatException);
      expect(() => _serviceWith([8]), throwsFormatException);
      expect(() => _serviceWith(['lundi']), throwsFormatException);
      final base = _data('team_service_published');
      expect(
        () => TeamService.fromJson({...base, 'type': 'brunch'}),
        throwsFormatException,
      );
      expect(
        () => TeamService.fromJson({...base, 'status': 'deleted'}),
        throwsFormatException,
      );
    });

    test('champ obligatoire absent : erreur de format', () {
      final base = {..._data('team_service_published')}..remove('start_time');
      expect(() => TeamService.fromJson(base), throwsFormatException);
    });

    test('brouillon de création : corps et empreinte', () {
      const draft = ServiceDraft(
        name: 'Service du soir',
        type: ServiceType.evening,
        startTime: '17:00',
        endTime: '22:00',
      );
      expect(draft.toJson(), {
        'name': 'Service du soir',
        'type': 'evening',
        'start_time': '17:00',
        'end_time': '22:00',
      });
      expect(draft.fingerprint, isNotEmpty);
    });

    test('types et statuts : clés du serveur', () {
      expect(ServiceType.values.map((t) => t.key), [
        'morning',
        'afternoon',
        'evening',
        'night',
        'full_day',
        'custom',
      ]);
      expect(ServiceType.parse('full_day'), ServiceType.fullDay);
      expect(ServiceStatus.parse('archived'), ServiceStatus.archived);
      expect(UnavailabilityType.parse('sick'), UnavailabilityType.sick);
      expect(() => UnavailabilityType.parse('holiday'), throwsFormatException);
    });

    test('filtres : statut visé', () {
      expect(ServiceFilter.all.status, isNull);
      expect(ServiceFilter.draft.status, ServiceStatus.draft);
      expect(UnavailabilityFilter.pending.isApproved, isFalse);
      expect(UnavailabilityFilter.approved.isApproved, isTrue);
    });
  });

  group('affectation', () {
    test('affectation lue avec son service et ses personnes', () {
      final assignment = TeamAssignment.fromJson(_data('team_assignment'));
      expect(assignment.id, assignmentId);
      expect(assignment.onDate, DateTime(2026, 12, 22));
      expect(assignment.notes, 'Prévoir les clés du bâtiment B.');
      expect(assignment.collaborator.userId, colleagueUserId);
      expect(assignment.assignedBy.label, 'Agence Test');
      expect(assignment.service.id, serviceId);
      expect(assignment.createdAt, DateTime.utc(2026, 12, 21, 10));
    });

    test('sans notes : null', () {
      expect(
        TeamAssignment.fromJson(_list('team_assignments')[1]).notes,
        isNull,
      );
    });

    test('brouillon : notes omises quand absentes', () {
      final draft = AssignmentDraft(
        serviceId: serviceId,
        userId: selfUserId,
        onDate: DateTime(2026, 12, 24),
      );
      expect(draft.toJson('2026-12-24'), {
        'service_id': serviceId,
        'user_id': selfUserId,
        'on_date': '2026-12-24',
      });
      final noted = AssignmentDraft(
        serviceId: serviceId,
        userId: selfUserId,
        onDate: DateTime(2026, 12, 24),
        notes: 'Clés',
      );
      expect(noted.toJson('2026-12-24')['notes'], 'Clés');
    });
  });

  group('indisponibilité', () {
    test('en attente : approbation absente', () {
      final item = TeamUnavailability.fromJson(
        _data('team_unavailability_pending'),
      );
      expect(item.type, UnavailabilityType.leave);
      expect(item.days, 4);
      expect(item.isApproved, isFalse);
      expect(item.approvedBy, isNull);
      expect(item.approvedAt, isNull);
      expect(item.reason, 'Congé de fin d’année');
      expect(item.collaborator.label, 'Esther Sossoukpé');
    });

    test('approuvée : approbateur et date lus', () {
      final item = TeamUnavailability.fromJson(
        _data('team_unavailability_approved'),
      );
      expect(item.isApproved, isTrue);
      expect(item.approvedBy!.label, 'Agence Test');
      expect(item.approvedAt, DateTime.utc(2026, 12, 21, 12));
    });

    test('couverture : bornes comprises', () {
      final item = TeamUnavailability.fromJson(
        _data('team_unavailability_pending'),
      );
      expect(item.covers(DateTime(2026, 12, 22)), isFalse);
      expect(item.covers(DateTime(2026, 12, 23)), isTrue);
      expect(item.covers(DateTime(2026, 12, 26)), isTrue);
      expect(item.covers(DateTime(2026, 12, 27)), isFalse);
      expect(item.isSingleDay, isFalse);
      expect(
        TeamUnavailability.fromJson(_list('team_unavailabilities')[1])
            .isSingleDay,
        isTrue,
      );
    });

    test('brouillon : motif omis quand absent', () {
      final draft = UnavailabilityDraft(
        userId: selfUserId,
        type: UnavailabilityType.training,
        startOn: DateTime(2026, 12, 28),
        endOn: DateTime(2026, 12, 29),
      );
      expect(draft.toJson('2026-12-28', '2026-12-29'), {
        'user_id': selfUserId,
        'type': 'training',
        'start_on': '2026-12-28',
        'end_on': '2026-12-29',
      });
    });
  });

  test('statistiques : compteurs des trois groupes', () {
    final stats = TeamStats.fromJson(_data('team_stats'));
    expect(stats.servicesTotal, 3);
    expect(stats.servicesPublished, 1);
    expect(stats.servicesDraft, 1);
    expect(stats.assignmentsTotal, 2);
    expect(stats.assignmentsInRange, 2);
    expect(stats.collaboratorsActive, 2);
    expect(stats.unavailabilitiesTotal, 2);
    expect(stats.unavailabilitiesPending, 1);
  });

  group('semaine', () {
    test('lundi de la semaine, quel que soit le jour', () {
      for (final day in [21, 23, 27]) {
        expect(
          PlanningWeek.containing(DateTime(2026, 12, day)).monday,
          DateTime(2026, 12, 21),
        );
      }
      expect(
        PlanningWeek.containing(DateTime(2026, 12, 20)).monday,
        DateTime(2026, 12, 14),
      );
    });

    test('sept jours, dimanche et lundi suivant', () {
      final week = PlanningWeek.containing(DateTime(2026, 12, 23));
      expect(week.days, hasLength(7));
      expect(week.sunday, DateTime(2026, 12, 27));
      expect(week.nextMonday, DateTime(2026, 12, 28));
      expect(week.contains(DateTime(2026, 12, 27)), isTrue);
      expect(week.contains(DateTime(2026, 12, 28)), isFalse);
      expect(week.contains(DateTime(2026, 12, 20)), isFalse);
    });

    test('semaine décalée à cheval sur deux années', () {
      final week = PlanningWeek.containing(DateTime(2026, 12, 23)).shifted(1);
      expect(week.monday, DateTime(2026, 12, 28));
      expect(week.sunday, DateTime(2027, 1, 3));
      expect(week.label, '28 déc. - 3 janv. 2026');
      expect(week.shifted(-1), PlanningWeek.containing(DateTime(2026, 12, 21)));
    });

    test('passage à l’heure d’hiver : toujours sept jours calendaires', () {
      final week = PlanningWeek.containing(DateTime(2026, 10, 27));
      expect(week.days.map((d) => d.day), [26, 27, 28, 29, 30, 31, 1]);
      expect(week.days.every((d) => d.hour == 0), isTrue);
    });
  });

  group('contenu de la semaine', () {
    final plan = WeekPlan(
      week: PlanningWeek.containing(DateTime(2026, 12, 21)),
      assignments: _list('team_assignments')
          .map(TeamAssignment.fromJson)
          .toList(),
      unavailabilities: _list('team_unavailabilities')
          .map(TeamUnavailability.fromJson)
          .toList(),
      events: _list('occurrences').map(EventOccurrence.fromJson).toList(),
      tasks: _list('tasks').map(PlanningTask.fromJson).toList(),
    );

    test('mardi : affectation et indisponibilité approuvée', () {
      final items = plan.itemsOf(DateTime(2026, 12, 22), WeekLayer.all);
      expect(items.map((i) => i.layer), [
        WeekLayer.assignments,
        WeekLayer.unavailabilities,
        WeekLayer.tasks,
      ]);
    });

    test('mercredi : tout, le congé couvre la période entière', () {
      final items = plan.itemsOf(DateTime(2026, 12, 23), WeekLayer.all);
      expect(items.map((i) => i.layer), [
        WeekLayer.assignments,
        WeekLayer.unavailabilities,
        WeekLayer.events,
      ]);
      expect(
        plan.itemsOf(DateTime(2026, 12, 26), WeekLayer.all).single,
        isA<UnavailabilityItem>(),
      );
    });

    test('un calque ne garde que sa famille', () {
      final day = DateTime(2026, 12, 23);
      expect(plan.itemsOf(day, WeekLayer.events).single, isA<EventItem>());
      expect(
        plan.itemsOf(day, WeekLayer.assignments).single,
        isA<AssignmentItem>(),
      );
      expect(plan.itemsOf(day, WeekLayer.tasks), isEmpty);
    });

    test('une tâche annulée n’apparaît jamais', () {
      final items = plan.itemsOf(DateTime(2026, 12, 31), WeekLayer.all);
      expect(items.whereType<TaskItem>(), isEmpty);
    });

    test('compteurs de la semaine : événements et tâches hors annulées', () {
      expect(plan.eventCount, 2);
      expect(plan.taskCount, 1);
    });

    test('un événement hors semaine n’est pas compté', () {
      final other = WeekPlan(
        week: PlanningWeek.containing(DateTime(2026, 12, 28)),
        assignments: const [],
        unavailabilities: const [],
        events: plan.events,
        tasks: plan.tasks,
      );
      expect(other.eventCount, 1);
      expect(other.taskCount, 1);
    });
  });
}
