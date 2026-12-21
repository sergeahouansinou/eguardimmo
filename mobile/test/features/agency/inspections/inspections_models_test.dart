import 'package:eguardimmo/features/agency/inspections/models/inspection.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_detail.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_remark.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_row.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'inspections_api.dart';

Map<String, Object?> _data(String name) =>
    (apiObject('agency/inspections/$name'))['data']! as Map<String, Object?>;

void main() {
  group('Inspection', () {
    test('lit une entrée publiée avec ses signataires déclarés', () {
      final inspection = Inspection.fromJson(
        _data('inspection_entry_published'),
      );
      expect(inspection.id, entryId);
      expect(inspection.kind, InspectionKind.entry);
      expect(inspection.performer, InspectionPerformer.agent);
      expect(inspection.performedOn, DateTime(2026, 11, 10));
      expect(inspection.signatories, hasLength(2));
      expect(inspection.signatories.first.capacity, 'Mandataire');
      expect(inspection.exitMatchesEntry, isNull);
      expect(inspection.isPublished, isTrue);
      expect(inspection.lockVersion, 2);
    });

    test('lit une sortie brouillon avec sa conformité déclarée', () {
      final inspection = Inspection.fromJson(_data('inspection_exit_draft'));
      expect(inspection.kind, InspectionKind.exit);
      expect(inspection.exitMatchesEntry, isFalse);
      expect(inspection.signatories, isEmpty);
      expect(inspection.isDraft, isTrue);
      expect(inspection.lockVersion, 1);
    });

    test('refuse un type inconnu et une conformité non booléenne', () {
      final bad = {..._data('inspection_exit_draft'), 'kind': 'autre'};
      expect(() => Inspection.fromJson(bad), throwsFormatException);
      final wrong = {
        ..._data('inspection_exit_draft'),
        'exit_matches_entry': 'oui',
      };
      expect(() => Inspection.fromJson(wrong), throwsFormatException);
    });

    test('un signataire survit à un aller-retour JSON', () {
      final signatory = Signatory.fromJson(const {
        'name': 'Agent Immo',
        'capacity': 'Mandataire',
        'date': '2026-11-10',
      });
      expect(Signatory.fromJson(signatory.toJson()), signatory);
      expect(signatory.toJson()['date'], '2026-11-10');
    });
  });

  group('InspectionRow', () {
    final page = parseInspectionRowsPage(
      apiFixture('agency/inspections/reporting_inspections'),
    );

    test('lit la page de la liste transversale', () {
      expect(page.rows, hasLength(3));
      expect(page.lastPage, 1);
    });

    test('compose les libellés du lot et des locataires', () {
      final row = page.rows.first;
      expect(row.isPublished, isTrue);
      expect(row.isSigned, isTrue);
      expect(row.unitLabel, contains('Résidence Chevalier'));
      expect(row.tenantsLabel, 'Louis Martins');
      expect(row.addressLine, contains('Marseille'));
    });

    test('supporte un lot et un auteur absents', () {
      final row = page.rows.last;
      expect(row.recordedBy, isNull);
      expect(row.addressLine, isNull);
      expect(row.isPublished, isFalse);
      expect(row.isSigned, isFalse);
      expect(row.tenantNames, hasLength(2));
    });
  });

  group('InspectionRemark', () {
    test('lit une remarque ouverte et une remarque traitée', () {
      final open = InspectionRemark.fromJson(
        ((apiObject('agency/inspections/remarks_open'))['data']!
                    as List<Object?>)
                .first!
            as Map<String, Object?>,
      );
      expect(open.isOpen, isTrue);
      expect(open.kind, RemarkKind.complement);
      final answered = InspectionRemark.fromJson(
        ((apiObject('agency/inspections/remarks_answered'))['data']!
                    as List<Object?>)
                .first!
            as Map<String, Object?>,
      );
      expect(answered.isOpen, isFalse);
      expect(answered.answer, RemarkAnswer.accepted);
      expect(answered.answerBody, 'Ajoutée au dossier.');
    });

    test('trie les photos par position', () {
      final remark = InspectionRemark.fromJson(
        ((apiObject('agency/inspections/remarks_open_with_photos'))['data']!
                    as List<Object?>)
                .first!
            as Map<String, Object?>,
      );
      expect(remark.photos.map((p) => p.position), [0, 1]);
    });
  });

  group('InspectionDetail.pickCounterpart', () {
    final rows = parseInspectionRowsPage(
      apiFixture('agency/inspections/reporting_inspections'),
    ).rows;

    test('une sortie est comparée à l’entrée qui la précède', () {
      final exit = Inspection.fromJson(_data('inspection_exit_draft'));
      expect(InspectionDetail.pickCounterpart(exit, rows)?.id, entryId);
    });

    test('une entrée est comparée à la sortie du bail', () {
      final entry = Inspection.fromJson(_data('inspection_entry_published'));
      expect(InspectionDetail.pickCounterpart(entry, rows)?.id, exitId);
    });

    test('sans état de sens opposé, il n’y a pas de contrepoint', () {
      final entry = Inspection.fromJson(_data('inspection_entry_published'));
      final onlyEntries = rows.where((r) => r.kind == InspectionKind.entry);
      expect(
        InspectionDetail.pickCounterpart(entry, onlyEntries.toList()),
        isNull,
      );
    });
  });
}
