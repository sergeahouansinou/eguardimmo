import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

typedef PickedAttachment = ({Uint8List bytes, String name, String mimeType});

/// Choix de pièces jointes sur l'appareil. Le type est déduit de l'extension
/// retenue ; le serveur relit le contenu et reste seul juge.
class AttachmentPicker() {
  static const mimeTypes = {
    'pdf': 'application/pdf',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'csv': 'text/csv',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  };

  Future<List<PickedAttachment>> pick({
    Set<String> extensions = const {'pdf', 'jpg', 'jpeg', 'png', 'webp'},
  }) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensions.toList(),
    );
    return [
      for (final file in files)
        if (mimeTypes[file.extension?.toLowerCase()] case final mime?)
          (bytes: await file.readAsBytes(), name: file.name, mimeType: mime),
    ];
  }
}
