import 'dart:typed_data';

import '../../../../core/documents/pdf_renderer.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/image_header.dart';

enum DocumentFormat(final String mimeType, final String extension) {
  pdf('application/pdf', 'pdf'),
  jpeg('image/jpeg', 'jpg'),
  png('image/png', 'png'),
  webp('image/webp', 'webp');

  static const accepted = 'PDF, JPEG, PNG ou WebP';
}

/// Contrôle du fichier avant tout envoi : taille et format réel (octets
/// d'en-tête, jamais le nom). Le serveur revérifie et fait foi.
abstract final class DocumentFileRules() {
  static const maxBytes = 10 * 1024 * 1024;
  static const allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png', 'webp'];

  static String tooLarge(int bytes) =>
      'Ce fichier pèse ${Formatters.fileSize(bytes)} ; la taille maximale est de ${Formatters.fileSize(maxBytes)}.';

  static const unsupported =
      'Format non accepté : déposez un fichier ${DocumentFormat.accepted}.';

  static const empty = 'Ce fichier est vide.';

  static DocumentFormat? formatOf(Uint8List bytes) {
    if (PdfRenderer.looksLikePdf(bytes)) return DocumentFormat.pdf;
    return switch (ImageHeaders.parse(bytes)?.format) {
      ImageFormat.jpeg => DocumentFormat.jpeg,
      ImageFormat.png => DocumentFormat.png,
      ImageFormat.webp => DocumentFormat.webp,
      null => null,
    };
  }

  static String? problem(Uint8List bytes) {
    if (bytes.isEmpty) return empty;
    if (bytes.length > maxBytes) return tooLarge(bytes.length);
    return formatOf(bytes) == null ? unsupported : null;
  }

  /// Le nom envoyé porte l'extension du contenu réel.
  static String nameWithExtension(String name, DocumentFormat format) {
    final dot = name.lastIndexOf('.');
    final base = dot > 0 ? name.substring(0, dot) : name;
    final current = dot > 0 ? name.substring(dot + 1).toLowerCase() : '';
    final matches = switch (format) {
      DocumentFormat.jpeg => current == 'jpg' || current == 'jpeg',
      _ => current == format.extension,
    };
    return matches ? name : '$base.${format.extension}';
  }
}
