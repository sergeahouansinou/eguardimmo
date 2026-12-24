import 'dart:typed_data';

import '../../../../core/utils/formatters.dart';
import '../models/inspection.dart';
import 'capture_models.dart';
import 'pdf_composer.dart';
import 'pdf_images.dart';

/// Rédige le PDF de l'état des lieux sur l'appareil : en-tête, compteurs,
/// pièces et éléments avec leur état et leurs photos, signatures ou refus
/// motivés. Le serveur conserve ce PDF comme pièce probante.
abstract final class InspectionReportPdf() {
  static Future<Uint8List> build(CaptureReport report) async {
    final header = report.header;
    final composer = PdfComposer(footer: '${header.reference} · eGuardImmo');
    composer
      ..text(header.agency, size: 14, bold: true)
      ..text(
        'Réf. ${header.reference} · ${Formatters.dateLong(header.performedOn)}',
        tone: PdfTone.muted,
      )
      ..space(4)
      ..rule()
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
    if (header.address case final address?) {
      composer.text('Adresse : $address', tone: PdfTone.muted);
    }
    if (header.tenants.isNotEmpty) {
      composer.text('Locataire : ${header.tenants}', tone: PdfTone.muted);
    }
    if (header.client case final client?) {
      composer.text(
        'Client présent : ${client.fullName} (${client.email})',
        tone: PdfTone.muted,
      );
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
    _meters(composer, report.elements);
    await _elements(composer, report.elements);
    if (report.preview) {
      composer
        ..space(10)
        ..text(
          'Aperçu avant signature : ce document n’est pas signé.',
          tone: PdfTone.warning,
        );
    } else {
      await _signatures(composer, report.signatures);
    }
    return composer.build();
  }

  static void _meters(PdfComposer composer, List<CaptureElement> elements) {
    final metered = [
      for (final element in elements)
        if (element.meter.trim().isNotEmpty) element,
    ];
    if (metered.isEmpty) return;
    composer.text('Compteurs relevés', size: 13, bold: true, after: 3);
    for (final element in metered) {
      composer.text(
        '${element.type} (${element.zone}) : ${element.meter.trim()}',
        indent: 6,
      );
    }
    composer.space(6);
  }

  static Future<void> _elements(
    PdfComposer composer,
    List<CaptureElement> elements,
  ) async {
    final zones = <String>[];
    for (final element in elements) {
      if (!zones.contains(element.zone)) zones.add(element.zone);
    }
    for (final zone in zones) {
      composer
        ..space(6)
        ..text(zone, size: 13, bold: true, after: 3);
      for (final element in elements.where((e) => e.zone == zone)) {
        composer.text(
          '${element.type} : ${element.condition.label}',
          bold: true,
          tone: element.condition.defect ? PdfTone.danger : PdfTone.ink,
          indent: 6,
        );
        if (element.comment.trim().isNotEmpty) {
          composer.text(element.comment.trim(), tone: PdfTone.muted, indent: 6);
        }
        if (element.photos.isNotEmpty) {
          composer.gallery([
            for (final photo in element.photos)
              await PdfImages.fromPhoto(photo),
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
