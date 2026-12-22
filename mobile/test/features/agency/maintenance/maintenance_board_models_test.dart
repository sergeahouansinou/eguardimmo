import 'package:eguardimmo/features/agency/equipment/models/equipment.dart';
import 'package:eguardimmo/features/agency/maintenance/models/maintenance_board.dart';
import 'package:eguardimmo/features/agency/maintenance/widgets/maintenance_stats_grid.dart';
import 'package:eguardimmo/features/agency/maintenance_plans/models/maintenance_plan.dart';
import 'package:eguardimmo/features/agency/models/agency_intervention.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';

const _fixtures = 'agency/maintenance/';

List<AgencyIntervention> _interventions() => [
  for (final entry
      in apiObject('${_fixtures}interventions_list')['data']! as List<Object?>)
    AgencyIntervention.fromJson(entry! as Map<String, Object?>),
];

void main() {
  final now = DateTime(2026, 11, 25, 12);

  group('aperçu', () {
    test('chiffres de la fixture réelle', () {
      final overview = MaintenanceOverview.fromJson(
        apiObject('${_fixtures}overview')['data']! as Map<String, Object?>,
      );
      expect(overview.equipmentTotal, 4);
      expect(overview.operational, 1);
      expect(overview.needsMaintenance, 1);
      expect(overview.plansOverdue, 1);
      expect(overview.interventionsThisMonth, 5);
      expect(overview.averageDays, isNull);
    });

    test('durée moyenne décimale ou absente', () {
      final data =
          apiObject('${_fixtures}overview')['data']! as Map<String, Object?>;
      final interventions = data['interventions']! as Map<String, Object?>;
      interventions['average_days'] = 3.5;
      expect(MaintenanceOverview.fromJson(data).averageDays, 3.5);
      expect(averageText(3.5), '3,5 j');
      expect(averageText(2), '2 j');
      expect(averageText(null), '—');
    });

    test('durée moyenne illisible : refus plutôt que valeur inventée', () {
      final data =
          apiObject('${_fixtures}overview')['data']! as Map<String, Object?>;
      (data['interventions']! as Map<String, Object?>)['average_days'] =
          'beaucoup';
      expect(
        () => MaintenanceOverview.fromJson(data),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('filtres du journal', () {
    final all = _interventions();

    List<String> refs(JournalFilter filter) => [
      for (final item in all)
        if (filter.accepts(item, now)) item.reference,
    ];

    test('toutes : les cinq statuts', () {
      expect(refs(JournalFilter.all), hasLength(5));
    });

    test('en retard : échéance passée et statut ouvert seulement', () {
      expect(refs(JournalFilter.overdue), ['INT-2026-0002', 'INT-2026-0001']);
      expect(JournalFilter.overdue.accepts(all.first, now), isFalse);
    });

    test('par statut', () {
      expect(refs(JournalFilter.inProgress), ['INT-2026-0002']);
      expect(refs(JournalFilter.scheduled), ['INT-2026-0001']);
      expect(refs(JournalFilter.reported), ['INT-2026-0003']);
      expect(refs(JournalFilter.quotes), ['INT-2026-0004']);
      expect(refs(JournalFilter.closed), isEmpty);
      expect(refs(JournalFilter.completed), isEmpty);
    });

    test('une annulée en retard n’est jamais « en retard »', () {
      final cancelled = all.firstWhere(
        (item) => item.status == InterventionStatus.cancelled,
      );
      expect(isOverdue(cancelled, DateTime(2030)), isFalse);
    });
  });

  group('équipements et plans', () {
    test('équipements de la fixture réelle', () {
      final list =
          apiObject('${_fixtures}equipment_list')['data']! as List<Object?>;
      final equipment = [
        for (final entry in list)
          Equipment.fromJson(entry! as Map<String, Object?>),
      ];
      expect(equipment.map((e) => e.status).toSet(), {
        EquipmentStatus.operational,
        EquipmentStatus.needsMaintenance,
        EquipmentStatus.underRepair,
        EquipmentStatus.outOfService,
      });
    });

    test('plans : actifs et inactifs, checklist comptée', () {
      final list =
          apiObject('${_fixtures}plans_list')['data']! as List<Object?>;
      final plans = [
        for (final entry in list)
          MaintenancePlan.fromJson(entry! as Map<String, Object?>),
      ];
      expect(plans.where((plan) => plan.isActive), hasLength(3));
      expect(plans.where((plan) => !plan.isActive), hasLength(1));
      final detail = MaintenancePlan.fromJson(
        apiObject('${_fixtures}plan_detail')['data']! as Map<String, Object?>,
      );
      expect(detail.checklist, hasLength(3));
      expect(detail.doneCount, 2);
    });

    test('statut d’équipement inconnu : refus explicite', () {
      final data =
          apiObject('${_fixtures}equipment_detail')['data']!
              as Map<String, Object?>;
      data['status'] = 'explosé';
      expect(() => Equipment.fromJson(data), throwsA(isA<FormatException>()));
    });
  });
}
