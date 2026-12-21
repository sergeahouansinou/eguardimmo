import 'dart:typed_data';

import 'package:eguardimmo/core/services/file_rejected_exception.dart';
import 'package:eguardimmo/features/agency/inspections/capture/capture_models.dart';
import 'package:eguardimmo/features/agency/inspections/capture/pdf_image.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection.dart';
import 'package:eguardimmo/features/agency/inspections/services/inspection_pdf_picker.dart';
import 'package:eguardimmo/features/agency/inspections/viewmodels/inspection_capture_viewmodel.dart';
import 'package:eguardimmo/features/agency/inspections/widgets/inspection_meta_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fake_platform_file.dart';

CaptureHeader get _header => CaptureHeader(
  kind: InspectionKind.entry,
  performedOn: DateTime(2026, 11, 10),
  performer: InspectionPerformer.agent,
  leaseLabel: 'BL-2026-87122',
);

SignatureImage get _ink => SignatureImage(
  png: Uint8List(8),
  pdf: PdfImage.rgba(rgba: Uint8List(16), width: 2, height: 2),
);

const _wall = CaptureElement(
  id: 'e1',
  area: 'Séjour',
  name: 'Murs',
  condition: ElementCondition.good,
);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('saisie sur l’appareil', () {
    test('regroupe les éléments par pièce et compte les défauts', () {
      final vm = InspectionCaptureViewModel(const [])
        ..saveElement(_wall)
        ..saveElement(
          const CaptureElement(
            id: 'e2',
            area: 'Cuisine',
            name: 'Évier',
            condition: ElementCondition.broken,
          ),
        )
        ..saveElement(_wall.copyWith(condition: ElementCondition.damaged));
      expect(vm.areas, ['Séjour', 'Cuisine']);
      expect(vm.elements, hasLength(2));
      expect(vm.defectCount, 2);
    });

    test('retirer un élément le supprime de la liste', () {
      final vm = InspectionCaptureViewModel(const [])
        ..saveElement(_wall)
        ..removeElement('e1');
      expect(vm.elements, isEmpty);
    });

    test('la génération exige au moins un élément', () async {
      final vm = InspectionCaptureViewModel(const []);
      expect(vm.canGenerate, isFalse);
      expect(await vm.generate(_header), isNull);
    });

    test('chacun doit signer ou refuser avant de pouvoir générer', () {
      final vm = InspectionCaptureViewModel([
        const CaptureSignature(name: 'Louis', capacity: 'Locataire'),
      ]);
      expect(vm.everyoneDecided, isFalse);
      vm.setSignature(
        0,
        CaptureSignature(
          name: 'Louis',
          capacity: 'Locataire',
          refusalReason: 'Désaccord',
          decidedOn: DateTime(2026, 11, 10),
        ),
      );
      expect(vm.everyoneDecided, isTrue);
    });

    test(
      'un refus motivé n’est pas déclaré comme signataire au serveur',
      () async {
        final vm = InspectionCaptureViewModel([
          CaptureSignature(
            name: 'Agent Immo',
            capacity: 'Mandataire',
            image: _ink,
            decidedOn: DateTime(2026, 11, 10),
          ),
          CaptureSignature(
            name: 'Louis',
            capacity: 'Locataire',
            refusalReason: 'Désaccord sur le parquet',
            decidedOn: DateTime(2026, 11, 10),
          ),
        ])..saveElement(_wall);
        final result = (await vm.generate(_header))!;
        expect(result.signatories.map((s) => s.name), ['Agent Immo']);
        expect(result.fileName, 'etat-des-lieux-entry-20261110.pdf');
        expect(String.fromCharCodes(result.pdf.take(5)), '%PDF-');
      },
    );

    test('ajouter, réinitialiser et retirer un signataire', () {
      final vm = InspectionCaptureViewModel(const [])
        ..addSignatory(name: 'Marie', capacity: 'Colocataire');
      expect(vm.signatures.single.decided, isFalse);
      vm.setSignature(
        0,
        CaptureSignature(
          name: 'Marie',
          capacity: 'Colocataire',
          image: _ink,
          decidedOn: DateTime(2026, 11, 10),
        ),
      );
      expect(vm.signatures.single.signed, isTrue);
      vm.resetSignature(0);
      expect(vm.signatures.single.decided, isFalse);
      vm.removeSignature(0);
      expect(vm.signatures, isEmpty);
    });

    test('le budget de photos diminue avec les photos ajoutées', () {
      final vm = InspectionCaptureViewModel(const [])
        ..saveElement(
          _wall.copyWith(
            photos: [CapturedPhoto(bytes: Uint8List(1000), name: 'a.jpg')],
          ),
        );
      expect(vm.photoBytes, 1000);
      expect(vm.photoCount, 1);
      expect(vm.photoRoom, InspectionCaptureViewModel.maxPhotoBytes - 1000);
    });
  });

  group('choix d’un PDF existant', () {
    final pdf = Uint8List.fromList('%PDF-1.7 contenu'.codeUnits);

    test('accepte un PDF et nettoie son nom', () async {
      final picked = await InspectionPdfPicker(
        pick: () async => FakePlatformFile('EDL entrée (final).pdf', pdf),
      ).pickPdf();
      expect(picked!.name, 'EDL_entr_e__final_.pdf');
      expect(picked.bytes, pdf);
    });

    test('rend null quand l’utilisateur annule', () async {
      expect(
        await InspectionPdfPicker(pick: () async => null).pickPdf(),
        isNull,
      );
    });

    test('refuse un fichier trop gros sans le lire', () async {
      final file = FakePlatformFile(
        'gros.pdf',
        pdf,
        declaredSize: 11 * 1024 * 1024,
      );
      await expectLater(
        InspectionPdfPicker(pick: () async => file).pickPdf(),
        throwsA(isA<FileRejectedException>()),
      );
      expect(file.read, isFalse);
    });

    test(
      'refuse un fichier qui n’est pas un PDF malgré son extension',
      () async {
        await expectLater(
          InspectionPdfPicker(
            pick: () async => FakePlatformFile(
              'faux.pdf',
              Uint8List.fromList('GIF89a....'.codeUnits),
            ),
          ).pickPdf(),
          throwsA(
            isA<FileRejectedException>().having(
              (e) => e.message,
              'message',
              contains('pas un PDF'),
            ),
          ),
        );
      },
    );

    test('ajoute .pdf à un nom sans extension', () async {
      final picked = await InspectionPdfPicker(
        pick: () async => FakePlatformFile('rapport', pdf),
      ).pickPdf();
      expect(picked!.name, 'rapport.pdf');
    });
  });

  group('métadonnées', () {
    test('une entrée n’a jamais de conformité', () {
      final controller = InspectionMetaController(
        initialKind: InspectionKind.exit,
        initialDate: DateTime(2026, 11, 10),
        initialExitMatches: true,
      );
      expect(controller.toMeta().exitMatchesEntry, isTrue);
      controller.setKind(InspectionKind.entry);
      expect(controller.toMeta().exitMatchesEntry, isNull);
      controller.dispose();
    });

    test('le type ne change pas quand il est verrouillé', () {
      final controller = InspectionMetaController(
        initialKind: InspectionKind.exit,
        initialDate: DateTime(2026, 11, 10),
        kindLocked: true,
      )..setKind(InspectionKind.entry);
      expect(controller.kind, InspectionKind.exit);
      controller.dispose();
    });

    test('dix signataires au plus', () {
      final controller = InspectionMetaController(
        initialKind: InspectionKind.entry,
        initialDate: DateTime(2026, 11, 10),
      );
      for (var i = 0; i < 12; i++) {
        controller.addSignatory(name: 'S$i', capacity: 'Locataire');
      }
      expect(controller.signatories, hasLength(10));
      expect(controller.canAddSignatory, isFalse);
      controller.dispose();
    });

    test('remplacer les signataires reprend ceux de la saisie', () {
      final controller =
          InspectionMetaController(
            initialKind: InspectionKind.entry,
            initialDate: DateTime(2026, 11, 10),
          )..replaceSignatories([
            Signatory(
              name: ' Agent ',
              capacity: 'Mandataire',
              date: DateTime(2026, 11, 10),
            ),
          ]);
      expect(controller.toMeta().signatories.single.name, 'Agent');
      controller.dispose();
    });
  });
}
