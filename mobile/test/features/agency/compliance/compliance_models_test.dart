import 'dart:typed_data';

import 'package:eguardimmo/core/services/file_rejected_exception.dart';
import 'package:eguardimmo/features/agency/compliance/models/attachment.dart';
import 'package:eguardimmo/features/agency/compliance/models/certificate.dart';
import 'package:eguardimmo/features/agency/compliance/models/certificate_draft.dart';
import 'package:eguardimmo/features/agency/compliance/models/certificate_state.dart';
import 'package:eguardimmo/features/agency/compliance/models/certificate_subject.dart';
import 'package:eguardimmo/features/agency/compliance/models/certificate_summary.dart';
import 'package:eguardimmo/features/agency/compliance/models/certificate_type.dart';
import 'package:eguardimmo/features/agency/compliance/models/compliance_access.dart';
import 'package:eguardimmo/features/agency/compliance/models/compliance_overview.dart';
import 'package:eguardimmo/features/agency/compliance/models/expiry_text.dart';
import 'package:eguardimmo/features/agency/compliance/models/subject_option.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'support/compliance_api.dart';

List<Map<String, Object?>> rows(String fixture) => [
  for (final row
      in (complianceFixture(fixture)! as Map<String, Object?>)['data']!
          as List<Object?>)
    row! as Map<String, Object?>,
];

List<Certificate> certificates() => [
  for (final row in rows('certificates')) Certificate.fromJson(row),
];

List<CertificateType> types() => [
  for (final row in rows('types')) CertificateType.fromJson(row),
];

void main() {
  group('Certificate', () {
    test('lit une pièce d’agence avec son émetteur et ses valeurs', () {
      final piece = certificates().firstWhere(
        (c) => c.id == guaranteeCertificateId,
      );
      expect(
        piece.subject,
        CertificateSubject(SubjectKind.organization, agencyOrgId),
      );
      expect(piece.type.semanticKey, 'financial_guarantee');
      expect(piece.state, CertificateState.toRenew);
      expect(piece.issuer?.id, partyId);
      expect(piece.issuer?.name, 'Édouard Gillet');
      expect(piece.issuedOn, DateTime(2026, 1, 15));
      expect(piece.expiresOn, DateTime(2027, 1, 15));
      expect(piece.values, {'guaranteed_amount': 110000});
      expect(piece.isCurrent, isTrue);
    });

    test(
      'accepte l’absence d’échéance, d’émetteur, de fichier et de valeurs',
      () {
        final piece = certificates().firstWhere(
          (c) => c.subject.kind == SubjectKind.unit,
        );
        expect(piece.expiresOn, isNull);
        expect(piece.issuer, isNull);
        expect(piece.storedFileId, isNull);
        expect(piece.reference, isNull);
        expect(piece.values, isEmpty);
      },
    );

    test('une pièce remplacée n’est plus la version courante', () {
      final history = [
        for (final row in rows('history')) Certificate.fromJson(row),
      ];
      expect(history.first.replacesId, oldDpeCertificateId);
      expect(history.first.isCurrent, isTrue);
      expect(history.last.id, oldDpeCertificateId);
      expect(history.last.replacedById, dpeCertificateId);
      expect(history.last.isCurrent, isFalse);
    });

    test('refuse un état ou un objet inconnu au lieu de les deviner', () {
      final row = Map<String, Object?>.of(rows('certificates').first)
        ..['state'] = 'archived';
      expect(() => Certificate.fromJson(row), throwsFormatException);
      final other = Map<String, Object?>.of(rows('certificates').first)
        ..['subject'] = {'type': 'vehicle', 'id': partyId};
      expect(() => Certificate.fromJson(other), throwsFormatException);
    });
  });

  group('CertificateSummary', () {
    test('lit les compteurs, la prochaine échéance et les alertes', () {
      final summary = CertificateSummary.fromJson(
        (complianceFixture('summary')! as Map<String, Object?>)['data']!
            as Map<String, Object?>,
      );
      expect(summary.total, 4);
      expect(summary.withFile, 3);
      expect(summary.withoutFile, 1);
      expect(summary.valid, 2);
      expect(summary.toRenew, 1);
      expect(summary.expired, 1);
      expect(summary.professionalCardValid, isTrue);
      expect(summary.nextExpiry?.days, 25);
      expect(summary.nextExpiry?.certificate.id, guaranteeCertificateId);
      expect(summary.alerts.map((c) => c.id), [
        dpeCertificateId,
        guaranteeCertificateId,
      ]);
    });
  });

  group('CertificateType', () {
    test('lit le schéma de champs du DPE', () {
      final dpe = types().firstWhere((t) => t.id == dpeTypeId);
      expect(dpe.label, 'Diagnostic de performance énergétique');
      expect(dpe.semanticKey, 'energy_performance');
      expect(dpe.defaultValidityMonths, 120);
      expect(dpe.reminderDays, 90);
      final energy = dpe.fields.firstWhere((f) => f.key == 'energy_class');
      expect(energy.kind, FieldKind.string);
      expect(energy.isRequired, isTrue);
      expect(energy.choices, ['A', 'B', 'C', 'D', 'E', 'F', 'G']);
      expect(
        dpe.fields.firstWhere((f) => f.key == 'ghg_class').isRequired,
        isFalse,
      );
    });

    test('lit un champ entier borné', () {
      final guarantee = types().firstWhere((t) => t.id == guaranteeTypeId);
      final amount = guarantee.fields.single;
      expect(amount.kind, FieldKind.integer);
      expect(amount.isRequired, isTrue);
      expect(amount.min, 0);
      expect(CertificateFieldLabels.of('guaranteed_amount'), 'Montant garanti');
    });

    test('un data_schema vide (liste PHP) ne donne aucun champ', () {
      final card = types().firstWhere((t) => t.key == 'professional_card');
      expect(card.fields, isEmpty);
      expect(card.hasFields, isFalse);
      final asbestos = types().firstWhere((t) => t.key == 'asbestos');
      expect(asbestos.defaultValidityMonths, isNull);
      expect(asbestos.semanticKey, isNull);
    });

    test('refuse un type de champ inconnu', () {
      expect(
        () => CertificateField.fromJson('x', {'type': 'blob'}),
        throwsFormatException,
      );
    });
  });

  group('ComplianceAccess', () {
    test('écriture pour le gestionnaire, lecture seule pour le comptable', () {
      Map<String, Object?> data(String fixture) =>
          (apiFixture(fixture)! as Map<String, Object?>)['data']!
              as Map<String, Object?>;
      expect(
        ComplianceAccess.fromJson(data('agency/roles_manager')).write,
        isTrue,
      );
      expect(
        ComplianceAccess.fromJson(data('agency/roles_accountant')).write,
        isFalse,
      );
    });

    test('refuse une matrice sans domaine documents', () {
      expect(
        () => ComplianceAccess.fromJson({
          'current_role': 'manager',
          'domains': [],
        }),
        throwsFormatException,
      );
    });
  });

  group('ComplianceOverview.expectedPieces', () {
    ComplianceOverview overview(List<Certificate> pieces) => ComplianceOverview(
      summary: CertificateSummary.fromJson(
        (complianceFixture('summary')! as Map<String, Object?>)['data']!
            as Map<String, Object?>,
      ),
      certificates: pieces,
      types: types(),
    );

    test(
      'couverte, à renouveler ou manquante selon les pièces de l’agence',
      () {
        final pieces = overview(certificates()).expectedPieces(agencyOrgId);
        expect(pieces.map((p) => p.type.key), [
          'professional_card',
          'financial_guarantee',
          'professional_liability',
        ]);
        expect(pieces.map((p) => p.coverage), [
          CoverageState.valid,
          CoverageState.expiring,
          CoverageState.missing,
        ]);
        expect(pieces.last.certificate, isNull);
      },
    );

    test('une pièce échue ne couvre plus l’obligation', () {
      final expired = certificates().firstWhere(
        (c) => c.id == cardCertificateId,
      );
      final stale = Certificate(
        id: expired.id,
        subject: expired.subject,
        type: expired.type,
        issuedOn: expired.issuedOn,
        state: CertificateState.expired,
        values: const {},
      );
      final pieces = overview([stale]).expectedPieces(agencyOrgId);
      expect(pieces.first.coverage, CoverageState.missing);
      expect(pieces.first.certificate, isNull);
    });

    test('une pièce d’un bail ne couvre pas l’agence', () {
      final lease = certificates().where(
        (c) => c.subject.kind == SubjectKind.lease,
      );
      final pieces = overview(lease.toList()).expectedPieces(agencyOrgId);
      expect(pieces.every((p) => p.coverage == CoverageState.missing), isTrue);
    });
  });

  group('Attachment.inspect', () {
    Uint8List jpeg() => Uint8List.fromList([
      0xFF,
      0xD8,
      0xFF,
      0xE0,
      0,
      16,
      0x4A,
      0x46,
      0x49,
      0x46,
      0,
      1,
      1,
      0,
      0,
      1,
      0,
      1,
      0,
      0,
      0xFF,
      0xC0,
      0,
      11,
      8,
      0,
      8,
      0,
      8,
      1,
      1,
      0x11,
      0,
    ]);

    test('reconnaît un PDF d’après ses octets, pas son nom', () {
      final file = Attachment.inspect(pdfBytes(), 'scan.png');
      expect(file.mimeType, 'application/pdf');
      expect(file.name, 'scan.pdf');
      expect(file.isImage, isFalse);
    });

    test('reconnaît un PNG et normalise le nom', () {
      final file = Attachment.inspect(pngHeader(), r'C:\tmp\photo.jpeg');
      expect(file.mimeType, 'image/png');
      expect(file.name, 'photo.png');
      expect(file.isImage, isTrue);
    });

    test('reconnaît un JPEG et donne un nom par défaut', () {
      final file = Attachment.inspect(jpeg(), '  ');
      expect(file.mimeType, 'image/jpeg');
      expect(file.name, 'piece.jpg');
    });

    test('refuse un fichier vide, trop gros ou d’un autre type', () {
      expect(
        () => Attachment.inspect(Uint8List(0), 'a.pdf'),
        throwsA(isA<FileRejectedException>()),
      );
      expect(
        () => Attachment.inspect(Uint8List(Attachment.maxBytes + 1), 'a.pdf'),
        throwsA(
          isA<FileRejectedException>().having(
            (e) => e.message,
            'message',
            contains('au maximum'),
          ),
        ),
      );
      expect(
        () => Attachment.inspect(
          Uint8List.fromList('MZ texte'.codeUnits),
          'virus.pdf',
        ),
        throwsA(
          isA<FileRejectedException>().having(
            (e) => e.message,
            'message',
            contains('pas accepté'),
          ),
        ),
      );
    });

    test('accepte exactement 10 Mo', () {
      final bytes = pdfBytes(Attachment.maxBytes);
      expect(
        Attachment.inspect(bytes, 'gros.pdf').bytes.length,
        Attachment.maxBytes,
      );
    });
  });

  group('CertificateDraft', () {
    final subject = CertificateSubject(SubjectKind.lease, leaseId);

    test('création : sujet, type, dates ISO, valeurs et fichier', () {
      final draft = CertificateDraft(
        issuedOn: DateTime(2026, 12, 21),
        subject: subject,
        typeId: dpeTypeId,
        reference: 'DPE-1',
        issuerPartyId: partyId,
        expiresOn: DateTime(2036, 12, 21),
        values: const {'energy_class': 'C'},
        storedFileId: uploadedFileId,
      );
      expect(draft.toCreateJson(), {
        'subject_type': 'lease',
        'subject_id': leaseId,
        'certificate_type_term_id': dpeTypeId,
        'reference': 'DPE-1',
        'issuer_party_id': partyId,
        'issued_on': '2026-12-21',
        'expires_on': '2036-12-21',
        'values': {'energy_class': 'C'},
        'stored_file_id': uploadedFileId,
      });
    });

    test('renouvellement : ni sujet ni type, champs vides omis', () {
      final draft = CertificateDraft(
        issuedOn: DateTime(2026, 12, 21),
        subject: subject,
        typeId: dpeTypeId,
        reference: '',
      );
      expect(draft.toRenewJson(), {'issued_on': '2026-12-21'});
    });
  });

  group('SubjectOption', () {
    test('lot, tiers, mandat et bail lus sur la ressource de leur module', () {
      final unit = SubjectOption.unit(rows('units').first);
      expect(unit.subject, CertificateSubject(SubjectKind.unit, unitId));
      expect(unit.title, 'LOT-28755');
      expect(unit.detail, 'Résidence Roy');
      expect(
        SubjectOption.party(rows('parties').first).title,
        'Édouard Gillet',
      );
      expect(
        SubjectOption.mandate(rows('mandates').first).detail,
        'SCI Delmas',
      );
      final lease = SubjectOption.lease(rows('leases').first);
      expect(lease.short, 'Bail BL-2026-76772');
      expect(
        lease.detailOrNull,
        'Résidence Roy · LOT-28755 — Édouard Gillet, Léa Gillet',
      );
    });

    test('l’organisation se désigne sans requête', () {
      final own = SubjectOption.organization(agencyOrgId);
      expect(own.title, 'Votre agence');
      expect(own.detailOrNull, isNull);
    });
  });

  group('ExpiryText', () {
    final today = DateTime(2026, 12, 21, 23, 59);

    test('compte les jours entre dates civiles, sans l’heure', () {
      expect(ExpiryText.daysUntil(DateTime(2026, 12, 22), today), 1);
      expect(ExpiryText.daysUntil(DateTime(2026, 12, 21), today), 0);
      expect(ExpiryText.daysUntil(DateTime(2026, 12, 1), today), -20);
    });

    test('formule l’échéance en français', () {
      expect(ExpiryText.relative(0), 'aujourd’hui');
      expect(ExpiryText.relative(1), 'demain');
      expect(ExpiryText.relative(25), 'dans 25 jours');
      expect(ExpiryText.relative(-1), 'échue depuis 1 jour');
      expect(ExpiryText.relative(-20), 'échue depuis 20 jours');
      expect(ExpiryText.remaining(-20), 'Échue depuis 20 jours');
    });

    test('une pièce sans échéance le dit', () {
      final piece = certificates().firstWhere((c) => c.expiresOn == null);
      expect(ExpiryText.of(piece, today), 'Sans échéance');
    });
  });
}
