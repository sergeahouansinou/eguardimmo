import 'dart:typed_data';

import 'package:eguardimmo/features/agency/inspections/capture/capture_models.dart';
import 'package:eguardimmo/features/agency/inspections/capture/pdf_image.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_catalog.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_commands.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_detail.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_element.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_remark.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_row.dart';
import 'package:flutter_test/flutter_test.dart';

import 'inspections_api.dart';

Inspection _inspection(String name) =>
    Inspection.fromJson(insFixture(name)['data']! as Map<String, Object?>);

void main() {
  group('Inspection', () {
    test('en cours : six éléments dans l’ordre, aucun PDF ni client', () {
      final inspection = _inspection('inspection_in_progress');
      expect(inspection.status, InspectionStatus.inProgress);
      expect(inspection.isInProgress, isTrue);
      expect(inspection.hasDocument, isFalse);
      expect(inspection.client, isNull);
      expect(inspection.lockVersion, 1);
      expect(inspection.elements, hasLength(6));
      expect(inspection.countLabel, '6 éléments');
      expect(inspection.zones, [
        'Entrée',
        'Salon',
        'Cuisine',
        'Chambre 1',
        'Salle de bain',
      ]);
      final murs = inspection.elements[1];
      expect(murs.condition, ElementCondition.fresh);
      expect(murs.photos.map((p) => p.position), [1, 2]);
    });

    test('enregistré : PDF, client et signataires dont un refus', () {
      final inspection = _inspection('inspection_recorded_show');
      expect(inspection.status, InspectionStatus.recorded);
      expect(inspection.hasDocument, isTrue);
      expect(inspection.client!.fullName, 'Awa Diallo');
      expect(inspection.signatories, hasLength(2));
      expect(inspection.signatories[0].refused, isFalse);
      expect(inspection.signatories[1].refused, isTrue);
      expect(
        inspection.signatories[1].refusalReason,
        "Désaccord sur l'état de la cuisine",
      );
    });

    test('publié : date de publication et statut dérivé', () {
      final inspection = _inspection('inspection_published_show');
      expect(inspection.isPublished, isTrue);
      expect(inspection.publishedAt, isNotNull);
    });

    test('sortie : conformité à l’entrée lue en booléen', () {
      expect(
        _inspection('inspection_exit_draft_show').exitMatchesEntry,
        isFalse,
      );
      expect(_inspection('inspection_in_progress').exitMatchesEntry, isNull);
    });

    test('statut inconnu : erreur de format, pas de valeur par défaut', () {
      final json = {
        ...insFixture('inspection_in_progress')['data']!
            as Map<String, Object?>,
        'status': 'archived',
      };
      expect(() => Inspection.fromJson(json), throwsFormatException);
    });

    test('Signatory.toJson : date ISO et motif seulement s’il existe', () {
      final signed = Signatory(
        name: 'A',
        capacity: 'Agent',
        date: DateTime(2026, 12, 21),
        outcome: SignatoryOutcome.signed,
      );
      expect(signed.toJson(), {
        'name': 'A',
        'capacity': 'Agent',
        'date': '2026-12-21',
        'outcome': 'signed',
      });
    });
  });

  group('InspectionElement', () {
    test('relevé : virgule affichée, absent sinon', () {
      final elements = _inspection('inspection_in_progress').elements;
      expect(elements.last.meterLabel, '142,380');
      expect(elements.first.meterLabel, isNull);
    });

    test('état inconnu : erreur de format', () {
      expect(() => ElementCondition.parse('dirty'), throwsFormatException);
    });

    test('défauts : endommagé, manquant et cassé seulement', () {
      expect(ElementCondition.values.where((c) => c.defect), [
        ElementCondition.damaged,
        ElementCondition.missing,
        ElementCondition.broken,
      ]);
    });

    test('compteur : singulier et pluriel', () {
      expect(elementsCountLabel(0), 'Aucun élément');
      expect(elementsCountLabel(1), '1 élément');
      expect(elementsCountLabel(2), '2 éléments');
    });
  });

  group('InspectionRow', () {
    test('liste transversale : lot, adresse, locataire et bail', () {
      final page = parseInspectionRowsPage(insFixture('reporting_inspections'));
      expect(page.lastPage, 1);
      expect(page.rows, hasLength(3));
      final entry = page.rows.last;
      expect(entry.reference, 'INS-000001');
      expect(entry.kind, InspectionKind.entry);
      expect(entry.status, InspectionStatus.published);
      expect(entry.title, 'Résidence Vallee');
      expect(entry.tenantsLabel, 'Denise Pichon');
      expect(entry.leaseReference, 'BL-2026-72687');
      expect(entry.addressLine, isNotNull);
      expect(entry.isPublished, isTrue);
    });

    test('liste vide : aucune ligne', () {
      expect(
        parseInspectionRowsPage(insFixture('reporting_inspections_none')).rows,
        isEmpty,
      );
    });
  });

  group('InspectionDetail et InspectionReport', () {
    final detail = InspectionDetail(
      inspection: _inspection('inspection_in_progress'),
      context: null,
    );

    test('compteurs et filtre par état', () {
      expect(detail.count(null), 6);
      expect(detail.count(ElementCondition.ok), 2);
      expect(detail.elementsOf(ElementCondition.missing), hasLength(1));
      expect(detail.title, 'INS-000001');
    });

    InspectionReport report(DateTime? start) => InspectionReport(
      inspection: _inspection('inspection_in_progress'),
      context: null,
      pdf: Uint8List(0),
      preview: false,
      pageCount: null,
      remarks: const [],
      leaseStart: start,
    );

    test('complément : dix jours après la réalisation', () {
      expect(report(null).complementUntil, DateTime(2026, 11, 20));
    });

    test('chauffage : un an et un mois après le début, moins un jour', () {
      expect(report(DateTime(2026, 1, 1)).heatingUntil, DateTime(2027, 1, 31));
      expect(report(DateTime(2026, 3, 15)).heatingUntil, DateTime(2027, 4, 14));
      expect(report(DateTime(2026, 1, 31)).heatingUntil, DateTime(2027, 2, 27));
      expect(report(null).heatingUntil, isNull);
    });
  });

  group('catalogues', () {
    test('libellés d’étage', () {
      expect(CatalogEntry.floorLabel(0), 'Rez-de-chaussée');
      expect(CatalogEntry.floorLabel(-1), 'Sous-sol');
      expect(CatalogEntry.floorLabel(3), 'Étage 3');
    });

    test('entrée de base lue avec son drapeau système', () {
      final zones = (insFixture('zones')['data']! as List)
          .cast<Map<String, Object?>>()
          .map(CatalogEntry.fromJson)
          .toList();
      expect(zones.first.system, isTrue);
      expect(zones.first.floorText, 'Rez-de-chaussée');
      final type = CatalogEntry.fromJson(
        insFixture('type_created')['data']! as Map<String, Object?>,
      );
      expect(type.system, isFalse);
      expect(type.floorText, isNull);
    });
  });

  group('remarques', () {
    test('ouverte puis répondue', () {
      InspectionRemark read(String name) => InspectionRemark.fromJson(
        ((insFixture(name)['data']! as List).first as Map<String, Object?>),
      );
      final open = read('remarks_open');
      expect(open.isOpen, isTrue);
      expect(open.kind.label, 'Complément');
      final answered = read('remarks_answered');
      expect(answered.isOpen, isFalse);
      expect(answered.answer, RemarkAnswer.accepted);
      expect(answered.answerBody, 'Ajoutée au dossier.');
    });
  });

  group('commandes et PDF', () {
    test('empreinte de brouillon d’élément : change avec chaque champ', () {
      const base = ElementDraft(
        zone: 'Salon',
        type: 'Murs',
        condition: ElementCondition.ok,
      );
      const other = ElementDraft(
        zone: 'Salon',
        type: 'Murs',
        condition: ElementCondition.broken,
      );
      expect(base.fingerprint, isNot(other.fingerprint));
      expect(ElementDraft.maxPhotos, 5);
    });

    test('CaptureSignature : signé, refusé ou sans décision', () {
      final image = SignatureImage(
        png: Uint8List(1),
        pdf: PdfImage.rgba(rgba: Uint8List(4), width: 1, height: 1),
      );
      final day = DateTime(2026, 12, 21);
      final signed = CaptureSignature(
        name: 'A',
        capacity: 'Agent',
        image: image,
        decidedOn: day,
      ).toSignatory()!;
      expect(signed.outcome, SignatoryOutcome.signed);
      final refused = CaptureSignature(
        name: 'B',
        capacity: 'Locataire',
        refusalReason: 'Désaccord',
        decidedOn: day,
      ).toSignatory()!;
      expect(refused.outcome, SignatoryOutcome.refused);
      expect(refused.refusalReason, 'Désaccord');
      expect(
        const CaptureSignature(name: 'C', capacity: 'Agent').toSignatory(),
        isNull,
      );
    });
  });
}
