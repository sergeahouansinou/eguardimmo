import 'dart:typed_data';

import '../../../../core/utils/formatters.dart';
import '../models/inspection.dart';
import 'capture_models.dart';
import 'pdf_composer.dart';
import 'pdf_images.dart';

/// Rédige le PDF de l'état des lieux saisi sur l'appareil : en-tête, pièces
/// et éléments avec leur état et leurs photos, signatures ou refus motivés.
/// Le serveur ne conserve que ce PDF et les signataires déclarés.
abstract final class InspectionReportPdf() {
  static Future<Uint8List> build(CaptureReport report) async {
    final header = report.header;
    final composer = PdfComposer(footer: 'État des lieux eGuardImmo');
    composer
      ..text(
        'État des lieux ${header.kind == InspectionKind.entry ? 'd’entrée' : 'de sortie'}',
        size: 20,
        bold: true,
        after: 6,
      )
      ..text('Bail ${header.leaseLabel}', size: 11, bold: true)
      ..text(
        'Réalisé le ${Formatters.dateLong(header.performedOn)} par ${header.performer.label.toLowerCase()}',
        tone: PdfTone.muted,
      );
    if (header.unitLabel case final unit?) {
      composer.text('Bien : $unit', tone: PdfTone.muted);
    }
    if (header.tenants.isNotEmpty) {
      composer.text('Locataire : ${header.tenants}', tone: PdfTone.muted);
    }
    composer
      ..space(4)
      ..rule();
    if (report.note.trim().isNotEmpty) {
      composer
        ..text('Observations générales', size: 12, bold: true, after: 3)
        ..text(report.note.trim())
        ..space(6);
    }
    await _elements(composer, report.elements);
    await _signatures(composer, report.signatures);
    return composer.build();
  }

  static Future<void> _elements(
    PdfComposer composer,
    List<CaptureElement> elements,
  ) async {
    final areas = <String>[];
    for (final element in elements) {
      if (!areas.contains(element.area)) areas.add(element.area);
    }
    for (final area in areas) {
      composer
        ..space(6)
        ..text(area, size: 13, bold: true, after: 3);
      for (final element in elements.where((e) => e.area == area)) {
        composer.text(
          '${element.name} : ${element.condition.label}',
          bold: true,
          tone: element.condition.defect ? PdfTone.danger : PdfTone.ink,
          indent: 6,
        );
        if (element.meter.trim().isNotEmpty) {
          composer.text('Relevé : ${element.meter.trim()}', indent: 6);
        }
        if (element.comment.trim().isNotEmpty) {
          composer.text(element.comment.trim(), tone: PdfTone.muted, indent: 6);
        }
        if (element.photos.isNotEmpty) {
          composer.gallery([
            for (final photo in element.photos)
              await PdfImages.fromPhoto(photo.bytes),
          ]);
        }
        composer.space(2);
      }
    }
    if (elements.isEmpty) {
      composer.text('Aucun élément n’a été relevé.', tone: PdfTone.muted);
    }
  }

  static Future<void> _signatures(
    PdfComposer composer,
    List<CaptureSignature> signatures,
  ) async {
    composer
      ..space(10)
      ..rule()
      ..text('Signatures', size: 14, bold: true, after: 4);
    for (final signature in signatures) {
      composer.text('${signature.name} · ${signature.capacity}', bold: true);
      final date = signature.decidedOn;
      if (signature.image case final SignatureImage image) {
        if (date != null) {
          composer.text(
            'Signé le ${Formatters.dateLong(date)}',
            tone: PdfTone.muted,
          );
        }
        composer.image(image.pdf, maxWidth: 180, maxHeight: 70);
      } else if (signature.refusalReason case final reason?) {
        composer
          ..text('A refusé de signer.', tone: PdfTone.danger)
          ..text('Motif : $reason', tone: PdfTone.muted);
      } else {
        composer.text('Signature non recueillie.', tone: PdfTone.warning);
      }
      composer.space(6);
    }
    composer.text(
      'Signatures manuscrites saisies sur l’écran d’un appareil.',
      size: 8,
      tone: PdfTone.muted,
    );
  }
}
