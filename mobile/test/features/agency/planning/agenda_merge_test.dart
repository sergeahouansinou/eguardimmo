import 'package:eguardimmo/features/agency/planning/models/agenda_conflicts.dart';
import 'package:eguardimmo/features/agency/planning/models/agenda_entry.dart';
import 'package:eguardimmo/features/agency/planning/models/intervention_visit.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_event.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_task.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planning_fixtures.dart';

List<Map<String, Object?>> _list(String name) =>
    (fixtureData(name)['data']! as List<Object?>).cast<Map<String, Object?>>();

List<EventOccurrence> _occurrences() =>
    _list('occurrences').map(EventOccurrence.fromJson).toList();

List<InterventionVisit> _visits() => [
  for (final json in _list('interventions_visits'))
    ...InterventionVisit.fromIntervention(json),
];

List<PlanningTask> _tasks() =>
    _list('tasks').map(PlanningTask.fromJson).toList();

EventEntry _event({
  required String id,
  String day = '2026-12-23',
  String? time = '10:30',
  List<Map<String, Object?>> attendees = const [],
}) => EventEntry(
  EventOccurrence.fromJson({
    ..._list('occurrences').first,
    'event_id': id,
    'occurrence_on': day,
    'start_time': time,
    'all_day': time == null,
    'starts_at': null,
    'attendees': attendees,
  }),
);

VisitEntry _visit({
  required String id,
  String day = '2026-12-23',
  String slot = 'morning',
  String status = 'confirmed',
  Map<String, Object?>? supplier = const {'id': 'sup-a', 'name': 'Plomberie A'},
}) => VisitEntry(
  InterventionVisit.fromIntervention({
    ..._list('interventions_visits').first,
    'id': 'int-$id',
    'supplier': supplier,
    'visits': [
      {'id': id, 'scheduled_on': day, 'slot': slot, 'status': status},
    ],
  }).single,
);

Map<String, Object?> _user(String id) => {
  'user_id': id,
  'party_id': null,
  'name': null,
};

List<ConflictKind> _kinds(List<AgendaEntry> entries) => [
  for (final c in ConflictDetector.detect(entries).conflicts) c.kind,
];

void main() {
  group('fusion de la semaine du 21 décembre', () {
    final entries = AgendaMerge.merge(
      events: _occurrences(),
      visits: _visits(),
      tasks: _tasks(),
      from: DateTime(2026, 12, 21),
      to: DateTime(2026, 12, 28),
    );

    test('les éléments hors période sont écartés', () {
      expect(entries, hasLength(5));
      expect(
        entries.every((e) => !e.day.isBefore(DateTime(2026, 12, 21))),
        isTrue,
      );
      expect(
        entries.every((e) => e.day.isBefore(DateTime(2026, 12, 28))),
        isTrue,
      );
    });

    test('la visite annulée est ignorée', () {
      final visits = entries.whereType<VisitEntry>().toList();
      expect(visits, hasLength(2));
      expect(visits.any((v) => v.visit.isCancelled), isFalse);
    });

    test('tri : jour, puis journée entière, créneaux et horaires, tâches', () {
      expect(entries.map((e) => e.title), [
        '[TEST] Tache mobile',
        'Fuite sous l’évier',
        'Robinet qui goutte',
        '[TEST] Rendez-vous mobile',
        '[TEST] Echeance journee',
      ]);
    });

    test('conflits : même prestataire et visite avec événement', () {
      final report = ConflictDetector.detect(entries);
      expect(report.count, 3);
      expect(report.conflicts.map((c) => c.kind), [
        ConflictKind.sameSupplier,
        ConflictKind.visitAndEvent,
        ConflictKind.visitAndEvent,
      ]);
      final task = entries.whereType<TaskEntry>().single;
      expect(report.concerns(task.key), isFalse);
      expect(report.concerns(entries[1].key), isTrue);
    });

    test('un calque ne retient que son type', () {
      expect(entries.where(AgendaLayer.visits.includes), hasLength(2));
      expect(entries.where(AgendaLayer.events.includes), hasLength(2));
      expect(entries.where(AgendaLayer.tasks.includes), hasLength(1));
      expect(entries.where(AgendaLayer.all.includes), hasLength(5));
    });
  });

  test('une tâche annulée n’apparaît pas dans l’agenda', () {
    final cancelled = PlanningTask.fromJson(
      fixtureData('task_cancelled')['data']! as Map<String, Object?>,
    );
    final entries = AgendaMerge.merge(
      events: const [],
      visits: const [],
      tasks: [cancelled],
      from: DateTime(2026, 12),
      to: DateTime(2027),
    );
    expect(entries, isEmpty);
  });

  group('conflit : deux événements', () {
    test('même heure et participant commun', () {
      final entries = [
        _event(id: 'a', attendees: [_user('u1'), _user('u2')]),
        _event(id: 'b', attendees: [_user('u2')]),
      ];
      expect(_kinds(entries), [ConflictKind.sameStart]);
    });

    test('même heure sans participant distinct', () {
      final entries = [
        _event(id: 'a', attendees: [_user('u1')]),
        _event(id: 'b'),
      ];
      expect(_kinds(entries), [ConflictKind.sameStart]);
    });

    test('même heure mais participants différents : pas de conflit', () {
      final entries = [
        _event(id: 'a', attendees: [_user('u1')]),
        _event(id: 'b', attendees: [_user('u2')]),
      ];
      expect(_kinds(entries), isEmpty);
    });

    test('heures différentes : pas de conflit', () {
      expect(
        _kinds([_event(id: 'a'), _event(id: 'b', time: '11:00')]),
        isEmpty,
      );
    });

    test('deux journées entières : pas de conflit', () {
      expect(
        _kinds([_event(id: 'a', time: null), _event(id: 'b', time: null)]),
        isEmpty,
      );
    });

    test('jours différents : pas de conflit', () {
      expect(
        _kinds([_event(id: 'a'), _event(id: 'b', day: '2026-12-24')]),
        isEmpty,
      );
    });
  });

  group('conflit : deux visites', () {
    test('même prestataire, même jour et créneau', () {
      expect(_kinds([_visit(id: 'v1'), _visit(id: 'v2')]), [
        ConflictKind.sameSupplier,
      ]);
    });

    test('même nom de prestataire sans identifiant commun', () {
      final entries = [
        _visit(id: 'v1'),
        _visit(
          id: 'v2',
          supplier: const {'id': 'sup-b', 'name': ' plomberie a '},
        ),
      ];
      expect(_kinds(entries), [ConflictKind.sameSupplier]);
    });

    test('prestataires différents ou créneaux différents : rien', () {
      expect(
        _kinds([
          _visit(id: 'v1'),
          _visit(
            id: 'v2',
            supplier: const {'id': 'sup-b', 'name': 'Électricité B'},
          ),
        ]),
        isEmpty,
      );
      expect(
        _kinds([_visit(id: 'v1'), _visit(id: 'v2', slot: 'evening')]),
        isEmpty,
      );
    });

    test('visites sans prestataire : rien', () {
      expect(
        _kinds([
          _visit(id: 'v1', supplier: null),
          _visit(id: 'v2', supplier: null),
        ]),
        isEmpty,
      );
    });
  });

  group('conflit : visite et événement', () {
    test('même créneau le même jour', () {
      expect(
        _kinds([
          _visit(id: 'v1', slot: 'afternoon'),
          _event(id: 'a', time: '14:00'),
        ]),
        [ConflictKind.visitAndEvent],
      );
    });

    test('bornes : 11 h 59 est le matin, 18 h est la soirée', () {
      expect(
        _kinds([
          _visit(id: 'v1', slot: 'afternoon'),
          _event(id: 'a', time: '11:59'),
        ]),
        isEmpty,
      );
      expect(
        _kinds([
          _visit(id: 'v1', slot: 'evening'),
          _event(id: 'a', time: '18:00'),
        ]),
        [ConflictKind.visitAndEvent],
      );
    });

    test('un événement sur la journée entière n’est pas concerné', () {
      expect(_kinds([_visit(id: 'v1'), _event(id: 'a', time: null)]), isEmpty);
    });
  });

  test('chaque règle est documentée pour la feuille « Pourquoi ? »', () {
    for (final kind in ConflictKind.values) {
      expect(kind.label, isNotEmpty);
      expect(kind.rule.length, greaterThan(40));
    }
    expect(ConflictKind.visitAndEvent.rule, contains('18 h'));
  });
}
