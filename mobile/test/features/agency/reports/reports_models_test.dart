import 'package:eguardimmo/features/agency/reports/models/attestation.dart';
import 'package:eguardimmo/features/agency/reports/models/management_report.dart';
import 'package:eguardimmo/features/agency/reports/models/report_commands.dart';
import 'package:eguardimmo/features/agency/reports/models/report_detail.dart';
import 'package:eguardimmo/features/agency/reports/models/report_enums.dart';
import 'package:eguardimmo/features/agency/reports/models/report_periods.dart';
import 'package:eguardimmo/features/agency/reports/models/reports_access.dart';
import 'package:eguardimmo/features/agency/reports/models/reports_board.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';

Map<String, Object?> _data(String name) =>
    apiObject(name)['data']! as Map<String, Object?>;

void main() {
  group('compte rendu', () {
    test('généré : lignes, lots et totaux', () {
      final detail = ReportDetail.fromJson(
        _data('agency/reports/report_generated'),
      );
      expect(detail.report.status, ReportStatus.generated);
      expect(detail.report.mandantName, 'William Gimenez');
      expect(detail.report.lockVersion, 2);
      expect(detail.report.totals.closingBalance!.minor, 70000);
      expect(detail.lines.map((l) => l.kind), [
        ReportLineKind.rentCalled,
        ReportLineKind.rentCollected,
      ]);
      expect(detail.units, hasLength(1));
      expect(detail.report.periodStart, DateTime(2026, 11));
    });

    test('brouillon : nom du mandant absent et totaux non calculés', () {
      final report = ManagementReport.fromJson(
        _data('agency/reports/report_draft'),
      );
      expect(report.status, ReportStatus.draft);
      expect(report.mandantName, isNull);
      expect(report.totals.isComputed, isFalse);
      expect(report.title, 'Compte rendu (brouillon)');
    });

    test('publié : numéro et statut', () {
      final report = ManagementReport.fromJson(
        _data('agency/reports/report_published'),
      );
      expect(report.number, 'CR-2027-0001');
      expect(report.status.isEditable, isFalse);
      expect(report.publishedAt, isNotNull);
    });

    test('statut inconnu : refusé, jamais deviné', () {
      expect(() => ReportStatus.parse('archived'), throwsFormatException);
    });

    test('programmé : isScheduled seulement tant que modifiable', () {
      final report = ManagementReport.fromJson(
        _data('agency/reports/report_scheduled'),
      );
      expect(report.scheduledFor, isNotNull);
      expect(report.status, ReportStatus.generated);
      expect(report.isScheduled, isTrue);
    });
  });

  group('tableau des périodes', () {
    test('lignes, compteurs et mandants à produire', () {
      final board = ReportsBoard.fromJson(
        _data('agency/reports/reports_board'),
      );
      expect(board.rows.single.state, BoardState.published);
      expect(board.rows.single.report!.number, 'CR-2027-0001');
      expect(board.counts.published, 1);
      expect(board.toProduce, isEmpty);
      expect(board.totalNet!.minor, 70000);
    });
  });

  group('attestations', () {
    test('loyer : période et totaux', () {
      final attestation = Attestation.fromJson(
        _data('agency/reports/attestation_rent'),
      );
      expect(attestation.number, 'ATT-000001');
      expect(attestation.type, AttestationType.rent);
      expect(attestation.totals!.total.minor, 70000);
      expect(attestation.periodEnd, DateTime(2026, 11, 30));
      expect(attestation.tenants.single.name, 'Alix Pelletier');
      expect(attestation.unit!.reference, 'LOT-71916');
    });

    test('domicile : date de situation, sans totaux', () {
      final attestation = Attestation.fromJson(
        _data('agency/reports/attestation_residence'),
      );
      expect(attestation.type, AttestationType.residence);
      expect(attestation.totals, isNull);
      expect(attestation.asOf, isNotNull);
    });

    test('commande de loyer : dates en jour, clé de rejeu stable', () {
      final command = AttestationCommand(
        leaseId: 'b',
        type: AttestationType.rent,
        periodStart: DateTime(2026, 11),
        periodEnd: DateTime(2026, 11, 30),
      );
      expect(command.toJson(), {
        'type': 'rent',
        'period_start': '2026-11-01',
        'period_end': '2026-11-30',
      });
      expect(command.fingerprint, command.fingerprint);
    });

    test('commande de domicile : as_of facultatif', () {
      expect(
        const AttestationCommand(
          leaseId: 'b',
          type: AttestationType.residence,
        ).toJson(),
        {'type': 'residence'},
      );
    });
  });

  group('droits', () {
    test('gestionnaire : prépare et publie, n’exporte pas', () {
      final access = ReportsAccess.fromJson(_data('agency/roles_manager'));
      expect(access.prepare, isTrue);
      expect(access.publish, isTrue);
      expect(access.canExport, isFalse);
      expect(access.canIssueAttestations, isTrue);
    });

    test(
      'comptable : prépare et exporte, ne publie pas, pas d’attestation',
      () {
        final access = ReportsAccess.fromJson(_data('agency/roles_accountant'));
        expect(access.prepare, isTrue);
        expect(access.publish, isFalse);
        expect(access.canExport, isTrue);
        expect(access.canIssueAttestations, isFalse);
      },
    );
  });

  group('périodes', () {
    final now = DateTime(2026, 12, 21);

    test('derniers mois : terminés, du plus récent au plus ancien', () {
      final months = ReportPeriods.lastMonths(now, count: 2);
      expect(months.first.start, DateTime(2026, 11));
      expect(months.first.end, DateTime(2026, 11, 30));
      expect(months.last.end, DateTime(2026, 10, 31));
      expect(ReportPeriods.validate(months.first, now), isNull);
    });

    test('trimestre échu : bornes exactes', () {
      final quarter = ReportPeriods.lastQuarters(now, count: 1).single;
      expect(quarter.start, DateTime(2026, 7));
      expect(quarter.end, DateTime(2026, 9, 30));
      expect(quarter.label, 'T3 2026');
    });

    test('période en cours ou trop longue : refusée avec une explication', () {
      final current = ReportPeriods.monthContaining(now);
      expect(ReportPeriods.validate(current, now), contains('terminée'));
      final long = ReportPeriod(
        kind: ReportPeriodKind.custom,
        start: DateTime(2025),
        end: DateTime(2026, 6, 30),
      );
      expect(ReportPeriods.validate(long, now), contains('12 mois'));
    });
  });

  test('création : corps envoyé au serveur', () {
    final command = NewReportCommand(
      periodKind: ReportPeriodKind.monthly,
      periodStart: DateTime(2026, 11),
      periodEnd: DateTime(2026, 11, 30),
      mandantIds: const ['m1'],
      sections: const [ReportSection.rent],
      options: const ReportOptions(),
      mode: CreationMode.draft,
    );
    expect(command.toJson(), {
      'period_kind': 'monthly',
      'period_start': '2026-11-01',
      'period_end': '2026-11-30',
      'mandant_ids': ['m1'],
      'sections': ['rent'],
      'options': {
        'letterhead': true,
        'reminder_detail': false,
        'receipts_attached': false,
      },
      'mode': 'draft',
      'notify': true,
    });
  });
}
