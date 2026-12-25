import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../../../core/documents/pdf_renderer.dart';
import '../../../../core/services/picker_copies.dart';
import '../../../../core/utils/image_header.dart';

typedef PickedDocument = ({Uint8List bytes, String name, String mimeType});

class const DocumentRejected(final String message) implements Exception {}

/// Choix d'un PDF ou d'une image sur l'appareil. Le type est lu dans les
/// octets, jamais dans le nom ; le serveur refait la vérification.
class const DocumentFilePicker() {
  static const maxBytes = 10 * 1024 * 1024;
  static const extensions = ['pdf', 'jpg', 'jpeg', 'png', 'webp'];
  static const unsupported =
      'Ce fichier n’est ni un PDF ni une image JPEG, PNG ou WebP.';
  static const tooLarge = 'Ce fichier dépasse 10 Mo.';

  Future<PickedDocument?> pick() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: extensions,
    );
    if (file == null) return null;
    try {
      return classify(await file.readAsBytes(), file.name);
    } finally {
      await PickerCopies.instance.release([file.path]);
    }
  }

  static PickedDocument classify(Uint8List bytes, String name) {
    if (bytes.length > maxBytes) throw const DocumentRejected(tooLarge);
    if (PdfRenderer.looksLikePdf(bytes)) {
      return (
        bytes: bytes,
        name: _named(name, 'pdf'),
        mimeType: 'application/pdf',
      );
    }
    final header = ImageHeaders.parse(bytes);
    if (header == null) throw const DocumentRejected(unsupported);
    final extension = header.format == ImageFormat.jpeg
        ? 'jpg'
        : header.format.name;
    return (
      bytes: bytes,
      name: _named(name, extension),
      mimeType: header.format.mimeType,
    );
  }

  static String _named(String name, String extension) {
    final base = name.replaceAll(RegExp(r'\.[A-Za-z0-9]{1,5}$'), '');
    return '${base.isEmpty ? 'document' : base}.$extension';
  }
}
