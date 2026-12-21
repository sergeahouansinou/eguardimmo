import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eguardimmo/core/services/file_rejected_exception.dart';
import 'package:eguardimmo/features/agency/inspections/capture/capture_catalog.dart';
import 'package:eguardimmo/features/agency/inspections/capture/capture_models.dart';
import 'package:eguardimmo/features/agency/inspections/capture/inspection_report_pdf.dart';
import 'package:eguardimmo/features/agency/inspections/capture/pdf_image.dart';
import 'package:eguardimmo/features/agency/inspections/capture/pdf_images.dart';
import 'package:eguardimmo/features/agency/inspections/capture/pdf_text.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<Uint8List> _png(int side) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    ui.Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF336699),
  );
  final image = await recorder.endRecording().toImage(side, side);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

CaptureHeader get _header => CaptureHeader(
  kind: InspectionKind.exit,
  performedOn: DateTime(2026, 11, 10),
  performer: InspectionPerformer.agent,
  leaseLabel: 'BL-2026-87122',
  unitLabel: 'Résidence Chevalier · LOT-74737',
  tenants: 'Louis Martins',
);

String _latin1(Uint8List bytes) => latin1.decode(bytes);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('PdfText', () {
    test('encode les accents du français en WinAnsi', () {
      expect(PdfText.encode('é'), [0xE9]);
      expect(PdfText.encode('à'), [0xE0]);
      expect(PdfText.encode('ç'), [0xE7]);
      expect(PdfText.encode('œ'), [0x9C]);
      expect(PdfText.encode('’'), [0x92]);
    });

    test('remplace un caractère hors jeu par un point d’interrogation', () {
      expect(PdfText.encode('日'), [0x3F]);
    });

    test('découpe un texte long sans dépasser la largeur', () {
      final lines = PdfText.wrap(
        'Un très long commentaire sur l’état du parquet de la chambre principale',
        11,
        150,
      );
      expect(lines.length, greaterThan(1));
      for (final line in lines) {
        expect(PdfText.width(line, 11), lessThanOrEqualTo(150));
      }
    });

    test('coupe un mot plus long que la ligne', () {
      final lines = PdfText.wrap('a' * 200, 11, 100);
      expect(lines.length, greaterThan(1));
      expect(lines.join(), 'a' * 200);
    });
  });

  group('InspectionReportPdf', () {
    test(
      'rédige un PDF structuré avec ses accents et son pied de page',
      () async {
        final bytes = await InspectionReportPdf.build(
          CaptureReport(
            header: _header,
            note: 'Logement rendu propre.',
            elements: const [
              CaptureElement(
                id: 'e1',
                area: 'Salon',
                name: 'Parquet',
                condition: ElementCondition.damaged,
                comment: 'Rayure profonde près de la fenêtre',
                meter: '',
              ),
              CaptureElement(
                id: 'e2',
                area: 'Cuisine',
                name: 'Compteur d’eau',
                condition: ElementCondition.good,
                meter: '1042',
              ),
            ],
            signatures: [
              CaptureSignature(
                name: 'Louis Martins',
                capacity: 'Locataire',
                refusalReason: 'Désaccord sur le parquet',
                decidedOn: DateTime(2026, 11, 10),
              ),
            ],
          ),
        );
        final text = _latin1(bytes);
        expect(text.startsWith('%PDF-1.4\n'), isTrue);
        expect(text.trimRight().endsWith('%%EOF'), isTrue);
        final startxref = RegExp(r'startxref\n(\d+)').firstMatch(text)!;
        final offset = int.parse(startxref.group(1)!);
        expect(text.substring(offset, offset + 4), 'xref');
        final size = int.parse(
          RegExp(r'/Size (\d+)').firstMatch(text)!.group(1)!,
        );
        expect(RegExp(r'\d{10} 00000 n').allMatches(text).length, size - 1);
        expect(text, contains('/Type /Page'));
      },
    );

    test('chaque objet est à l’offset annoncé par la table xref', () async {
      final bytes = await InspectionReportPdf.build(
        CaptureReport(
          header: _header,
          elements: const [
            CaptureElement(
              id: 'e1',
              area: 'Salon',
              name: 'Mur',
              condition: ElementCondition.good,
            ),
          ],
          signatures: const [],
        ),
      );
      final text = _latin1(bytes);
      final xref = text.indexOf('xref\n');
      final entries = RegExp(r'(\d{10}) 00000 n')
          .allMatches(text.substring(xref))
          .toList();
      for (var i = 0; i < entries.length; i++) {
        final offset = int.parse(entries[i].group(1)!);
        expect(text.substring(offset).startsWith('${i + 1} 0 obj'), isTrue);
      }
    });

    test(
      'passe sur plusieurs pages quand il y a beaucoup d’éléments',
      () async {
        final bytes = await InspectionReportPdf.build(
          CaptureReport(
            header: _header,
            elements: [
              for (var i = 0; i < 80; i++)
                CaptureElement(
                  id: 'e$i',
                  area: 'Pièce ${i ~/ 10}',
                  name: 'Élément $i',
                  condition: ElementCondition.fresh,
                  comment: 'Commentaire de l’élément numéro $i',
                ),
            ],
            signatures: const [],
          ),
        );
        final pages = RegExp(r'/Type /Page\b')
            .allMatches(_latin1(bytes))
            .length;
        expect(pages, greaterThan(2));
      },
    );

    testWidgets('intègre une photo et une signature manuscrite', (
      tester,
    ) async {
      final photo = (await tester.runAsync(() => _png(40)))!;
      final bytes = (await tester.runAsync(
        () => InspectionReportPdf.build(
          CaptureReport(
            header: _header,
            elements: [
              CaptureElement(
                id: 'e1',
                area: 'Salon',
                name: 'Mur',
                condition: ElementCondition.damaged,
                photos: [CapturedPhoto(bytes: photo, name: 'mur.png')],
              ),
            ],
            signatures: [
              CaptureSignature(
                name: 'Agent Immo',
                capacity: 'Mandataire',
                image: SignatureImage(
                  png: photo,
                  pdf: PdfImage.rgba(
                    rgba: Uint8List(4 * 4 * 4),
                    width: 4,
                    height: 4,
                  ),
                ),
                decidedOn: DateTime(2026, 11, 10),
              ),
            ],
          ),
        ),
      ))!;
      expect(RegExp(r'/Subtype /Image').allMatches(_latin1(bytes)).length, 2);
    });
  });

  group('PdfImages', () {
    test('refuse un fichier qui n’est pas une image', () async {
      await expectLater(
        PdfImages.fromPhoto(Uint8List.fromList(List.filled(64, 7))),
        throwsA(isA<FileRejectedException>()),
      );
    });

    test('lit le nombre de composantes d’un JPEG', () {
      final jpeg = Uint8List.fromList([
        0xFF, 0xD8, 0xFF, 0xC0, 0, 17, 8, 0, 8, 0, 8, 3, //
        1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1,
      ]);
      expect(PdfImages.jpegComponents(jpeg), 3);
    });
  });

  group('CaptureCatalog', () {
    test('propose des pièces et des éléments sans doublon', () {
      expect(CaptureCatalog.areas, isNotEmpty);
      expect(
        CaptureCatalog.areas.toSet(),
        hasLength(CaptureCatalog.areas.length),
      );
      expect(CaptureCatalog.elementsFor('Cuisine'), contains('Évier'));
      expect(CaptureCatalog.elementsFor('Pièce inventée'), isNotEmpty);
    });
  });
}
