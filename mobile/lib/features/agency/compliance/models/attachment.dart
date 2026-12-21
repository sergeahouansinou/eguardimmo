import 'dart:typed_data';

import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/image_header.dart';

/// Pièce justificative prête à l'envoi : type réel lu dans les octets, jamais
/// déduit de l'extension, taille bornée comme le fait le serveur (catégorie
/// `certificate` : PDF, JPEG, PNG, WebP ; 10 Mo).
class const Attachment({
  required final Uint8List bytes,
  required final String name,
  required final String mimeType,
}) {
  static const maxBytes = 10 * 1024 * 1024;
  static const pdfMime = 'application/pdf';
  static const accepted = 'PDF, JPEG, PNG ou WebP · 10 Mo maximum';

  /// Refuse avec un message pour l'utilisateur ; ne lit que l'en-tête.
  factory Attachment.inspect(Uint8List bytes, String name) {
    if (bytes.isEmpty) {
      throw const FileRejectedException('Ce fichier est vide.');
    }
    if (bytes.length > maxBytes) {
      throw FileRejectedException(
        'Ce fichier fait ${Formatters.fileSize(bytes.length)} : '
        '${Formatters.fileSize(maxBytes)} au maximum.',
      );
    }
    final (mime, extension) = _kindOf(bytes);
    return Attachment(
      bytes: bytes,
      name: _nameWith(name, extension),
      mimeType: mime,
    );
  }

  bool get isImage => mimeType != pdfMime;

  static (String, String) _kindOf(Uint8List bytes) {
    if (bytes.length >= 5 && String.fromCharCodes(bytes.take(5)) == '%PDF-') {
      return (pdfMime, 'pdf');
    }
    return switch (ImageHeaders.parse(bytes)?.format) {
      ImageFormat.jpeg => ('image/jpeg', 'jpg'),
      ImageFormat.png => ('image/png', 'png'),
      ImageFormat.webp => ('image/webp', 'webp'),
      null => throw const FileRejectedException(
        'Ce format n’est pas accepté : choisissez un PDF, une image JPEG, PNG ou WebP.',
      ),
    };
  }

  static String _nameWith(String name, String extension) {
    final trimmed = name.trim().split(RegExp(r'[\\/]')).last;
    final dot = trimmed.lastIndexOf('.');
    final stem = (dot > 0 ? trimmed.substring(0, dot) : trimmed).trim();
    return '${stem.isEmpty ? 'piece' : stem}.$extension';
  }
}
