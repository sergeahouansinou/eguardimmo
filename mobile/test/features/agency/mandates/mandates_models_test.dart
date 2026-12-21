import 'package:eguardimmo/core/models/money.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandant.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandant_statement.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandate.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandate_commands.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandate_detail.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandate_documents.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandate_end_request.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandate_enums.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandate_format.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandate_options.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandate_overview.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandate_term_defaults.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandates_access.dart';
import 'package:eguardimmo/features/agency/mandates/models/termination_preview.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'support/mandates_api.dart';

Map<String, Object?> data(String name) =>
    (mandatesFixture(name)! as Map<String, Object?>)['data']!
        as Map<String, Object?>;

List<Map<String, Object?>> items(String name) => [
  for (final item
      in (mandatesFixture(name)! as Map<String, Object?>)['data']!
          as List<Object?>)
    item! as Map<String, Object?>,
];

void main() {
  group('Mandate', () {
    test('lit une ligne de liste : mandant, période, lots et honoraires', () {
      final mandate = Mandate.fromJson(items('list_active').first);
      expect(mandate.id, activeId);
      expect(mandate.reference, 'MD-2026-0001');
      expect(mandate.status, MandateStatus.active);
      expect(mandate.mandant.displayName, 'SCI Delmas');
      expect(mandate.typeLabel, 'Gestion');
      expect(mandate.endDate, DateTime(2028, 12, 31));
      expect(mandate.tacitRenewal, isTrue);
      expect(mandate.hasEndRequest, isTrue);
      expect(mandate.lockVersion, 3);
      expect(mandate.isArchived, isFalse);
      expect(mandate.units.single.label, 'Résidence Roy · LOT-28755');
      expect(mandate.unitsText, '1 lot');
      expect(mandate.terms!.feeBasisPoints, 700);
      expect(mandate.terms!.feeText, '7 % du loyer');
    });

    test('un mandat archivé porte sa date d’archivage', () {
      final mandate = Mandate.fromJson(items('list_archived').single);
      expect(mandate.isArchived, isTrue);
      expect(mandate.status, MandateStatus.terminated);
      expect(mandate.terms, isNull);
      expect(mandate.unitsText, '0 lots');
    });

    test('un honoraire au forfait se lit en montant mensuel', () {
      final mandate = Mandate.fromJson(items('list_active').last);
      expect(mandate.status, MandateStatus.draft);
      expect(mandate.terms!.feeKind, FeeKind.flat);
      expect(mandate.terms!.feeFlatAmount, const Money(45000, 'EUR'));
      expect(mandate.terms!.feeText, endsWith('par mois'));
    });

    test('un statut inconnu est refusé au lieu d’être deviné', () {
      final json = {...items('list_active').first, 'status': 'inconnu'};
      expect(() => Mandate.fromJson(json), throwsA(isA<FormatException>()));
    });

    test('un champ obligatoire absent lève une erreur explicite', () {
      final json = {...items('list_active').first}..remove('lock_version');
      expect(() => Mandate.fromJson(json), throwsA(isA<Exception>()));
    });
  });

  group('MandateDetail', () {
    test('lit les conditions, la signature et l’historique des honoraires', () {
      final detail = MandateDetail.fromJson(data('detail_active'));
      expect(detail.renewalMonths, 12);
      expect(detail.noticeMonths, 3);
      expect(detail.signedOn, DateTime(2026, 1, 1));
      expect(detail.signedFileId, libraryFileId);
      expect(detail.termination, isNull);
      expect(detail.note, 'Mandat de gestion locative');
      expect(detail.termsHistory, hasLength(2));
      expect(detail.termsHistory.first.validTo, DateTime(2026, 6, 30));
      expect(detail.termsHistory.last.reason, TermReason.amendment);
      expect(detail.lockVersion, 3);
    });

    test('lit la résiliation d’un mandat terminé', () {
      final detail = MandateDetail.fromJson(data('detail_archived'));
      expect(detail.termination!.reason, 'Vente du bien');
      expect(detail.termination!.effectiveOn, DateTime(2025, 12, 31));
      expect(detail.termination!.note, isNull);
    });
  });

  group('Demande de fin et pièces', () {
    test('« data » null signifie qu’aucune demande n’a jamais été faite', () {
      expect(
        MandateEndRequest.parse(mandatesFixture('end_request_none')),
        isNull,
      );
    });

    test('lit une demande en attente puis écartée', () {
      final pending = MandateEndRequest.parse(
        mandatesFixture('end_request_pending'),
      )!;
      expect(pending.isPending, isTrue);
      expect(pending.reason, 'Je vends mon bien');
      final dismissed = MandateEndRequest.parse(
        mandatesFixture('end_request_dismissed'),
      )!;
      expect(dismissed.isPending, isFalse);
      expect(dismissed.status, EndRequestStatus.dismissed);
      expect(dismissed.decisionNote, 'Préavis en cours');
    });

    test(
      'distingue une pièce partagée d’une pièce dont le partage est retiré',
      () {
        final documents = [
          for (final item in items('documents')) MandateDocument.fromJson(item),
        ];
        expect(documents.first.isShared, isTrue);
        expect(documents.first.kind, MandateDocumentKind.mandate);
        expect(documents.first.uploadedByOwner, isFalse);
        expect(documents.last.isShared, isFalse);
        expect(documents.last.uploadedByOwner, isTrue);
      },
    );

    test('seule une pièce analysée « clean » est lisible', () {
      final files = [
        for (final item in items('library')) LibraryFile.fromJson(item),
      ];
      expect(files.first.readable, isTrue);
      expect(files.first.name, 'Mandat signé.pdf');
      expect(files.last.readable, isFalse);
    });
  });

  group('Honoraires et droits', () {
    test('lit les honoraires par défaut avec leur version', () {
      final defaults = MandateTermDefaults.fromJson(data('term_defaults'));
      expect(defaults.feeBasisPoints, 800);
      expect(defaults.payoutDay, 5);
      expect(defaults.feeMinimum, const Money(2000, 'EUR'));
      expect(defaults.lockVersion, 2);
      expect(defaults.taxMode, FeeTaxMode.exclTax);
    });

    test('les droits viennent de la matrice des rôles', () {
      final manager = MandatesAccess.fromJson(
        (apiFixture('agency/roles_manager')! as Map<String, Object?>)['data']!
            as Map<String, Object?>,
      );
      expect(manager.write, isTrue);
      expect(manager.documents, isTrue);
      expect(manager.defaults, isFalse);
      final accountant = MandatesAccess.fromJson(
        (apiFixture('agency/roles_accountant')!
                as Map<String, Object?>)['data']!
            as Map<String, Object?>,
      );
      expect(accountant.write, isFalse);
      expect(accountant.documents, isFalse);
    });

    test('les types de mandat et les choix se lisent tels que servis', () {
      final type = MandateTypeOption.fromJson(items('mandate_types').first);
      expect(type.label, 'Gestion');
      final unit = UnitOption.fromJson(items('units').first);
      expect(unit.label, 'Résidence Roy · LOT-28755');
      final party = PartyOption.fromJson(items('parties').first);
      expect(party.isCompany, isTrue);
    });
  });

  group('Module Reporting', () {
    test('lit une ligne de la liste des mandants', () {
      final rows = [
        for (final item in items('mandants')) MandantRow.fromJson(item),
      ];
      expect(rows.first.id, mandantId);
      expect(rows.first.state, MandantState.active);
      expect(rows.first.monthlyRent, const Money(85000, 'EUR'));
      expect(rows.first.payable, const Money(62000, 'EUR'));
      expect(rows.first.debt, isNull);
      expect(rows.last.state, MandantState.draft);
      expect(rows.last.mandant.typeText, 'Particulier');
    });

    test('lit la fiche mandant : mandats, reversements, solde dû', () {
      final overview = MandantOverview.fromJson(data('mandant_overview'));
      expect(overview.mandant.displayName, 'SCI Delmas');
      expect(overview.address!.oneLine, contains('69002 Lyon'));
      expect(overview.ibanLast4, '1234');
      expect(overview.unitCount, 1);
      expect(overview.mandates.first.feeText, '7 % du loyer');
      expect(overview.mandates.last.feeText, isNull);
      expect(overview.mandates.last.state, MandantState.ended);
      expect(overview.payouts.single.batchNumber, 'RV-2026-12');
      expect(overview.overdue.isZero, isTrue);
    });

    test(
      'lit la vue d’ensemble du mandat : historique, pièces, lots loués',
      () {
        final overview = MandateOverview.fromJson(data('mandate_overview'));
        expect(overview.history.map((e) => e.type), [
          MandateEventType.signed,
          MandateEventType.amended,
          MandateEventType.payoutExecuted,
        ]);
        expect(overview.history.last.amount, const Money(61000, 'EUR'));
        expect(overview.fileNames[libraryFileId], 'Mandat signé.pdf');
        final letting = overview.lettingOf(unitId)!;
        expect(letting.inDebt, isTrue);
        expect(letting.vacant, isFalse);
        expect(letting.tenants, ['Camille Martin']);
        expect(overview.lettingOf('autre'), isNull);
        expect(overview.nextPayoutOn, DateTime(2027, 1, 5));
      },
    );

    test('lit l’aperçu de clôture tel que calculé par le serveur', () {
      final preview = TerminationPreview.fromJson(data('termination_preview'));
      expect(preview.noticeMonths, 3);
      expect(preview.earliestEffectiveOn, DateTime(2027, 3, 21));
      expect(preview.effectiveOn, DateTime(2027, 3, 31));
      expect(preview.finalPayoutOn, DateTime(2027, 4, 5));
      expect(preview.overdue, const Money(85000, 'EUR'));
      expect(preview.depositsHeld, const Money(85000, 'EUR'));
      expect(preview.pendingPayouts, 1);
      expect(preview.leases.single.tenants, ['Camille Martin']);
    });

    test('lit le relevé du compte mandant', () {
      final statement = MandantStatement.fromJson(
        mandatesFixture('statement')! as Map<String, Object?>,
      );
      expect(statement.opening.isZero, isTrue);
      expect(statement.closing, const Money(62000, 'EUR'));
      expect(statement.lines, hasLength(2));
      expect(statement.lines.last.debit, const Money(23000, 'EUR'));
      expect(statement.lines.first.isReversal, isFalse);
    });
  });

  group('Saisie des montants', () {
    test(
      'les taux se saisissent en pourcentage et se stockent en points de base',
      () {
        expect(BasisPoints.parse('7'), 700);
        expect(BasisPoints.parse('7,5'), 750);
        expect(BasisPoints.parse('7.25'), 725);
        expect(BasisPoints.parse('abc'), isNull);
        expect(BasisPoints.parse('101'), isNull);
        expect(BasisPoints.text(750), '7,5 %');
        expect(BasisPoints.input(800), '8');
      },
    );

    test('les montants se saisissent en unités entières de la devise', () {
      expect(MinorUnits.parse('450', 'EUR'), 45000);
      expect(MinorUnits.parse('450,50', 'EUR'), 45050);
      expect(MinorUnits.parse('450', 'XOF'), 450);
      expect(MinorUnits.parse('450,5', 'XOF'), isNull);
      expect(MinorUnits.parse('-1', 'EUR'), isNull);
      expect(MinorUnits.input(45050, 'EUR'), '450,50');
      expect(MinorUnits.input(450, 'XOF'), '450');
    });
  });

  group('Commandes', () {
    test('un avenant n’envoie que les conditions modifiées', () {
      final json = AmendCommand(
        effectiveOn: DateTime(2027, 1, 1),
        signedFileId: libraryFileId,
        feeBasisPoints: 650,
      ).toJson(4);
      expect(json, {
        'lock_version': 4,
        'effective_on': '2027-01-01',
        'signed_file_id': libraryFileId,
        'fee_basis_points': 650,
      });
    });

    test('modifier un mandat en cours n’envoie que renouvellement et note', () {
      expect(
        const MandateChanges(
          tacitRenewal: false,
          renewalMonths: 6,
          note: null,
        ).toJson(3),
        {
          'lock_version': 3,
          'tacit_renewal': false,
          'renewal_months': 6,
          'note': null,
        },
      );
    });

    test('un forfait n’envoie pas de taux, un pourcentage pas de forfait', () {
      const flat = TermsInput(
        feeKind: FeeKind.flat,
        feeBasisPoints: null,
        feeFlatMinor: 45000,
        payoutDay: 5,
        worksLimitMinor: 0,
        feeBase: FeeBase.rent,
        feeMinimumMinor: 0,
        taxMode: FeeTaxMode.exclTax,
      );
      expect(flat.toJson().containsKey('fee_basis_points'), isFalse);
      expect(flat.toJson()['fee_flat_amount'], 45000);
      const percentage = TermsInput(
        feeKind: FeeKind.percentage,
        feeBasisPoints: 800,
        feeFlatMinor: null,
        payoutDay: 5,
        worksLimitMinor: 0,
        feeBase: FeeBase.rent,
        feeMinimumMinor: 0,
        taxMode: FeeTaxMode.exclTax,
      );
      expect(percentage.toJson().containsKey('fee_flat_amount'), isFalse);
      expect(percentage.toJson()['fee_basis_points'], 800);
    });
  });
}
