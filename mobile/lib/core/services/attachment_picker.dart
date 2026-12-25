import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'picker_copies.dart';

typedef PickedAttachment = ({Uint8List bytes, String name, String mimeType});

/// Choix de pièces jointes sur l'appareil. Le type est déduit de l'extension
/// retenue ; le serveur relit le contenu et reste seul juge.
class AttachmentPicker({
  final Future<List<PlatformFile>> Function(List<String> extensions)? _pick,
}) {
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
    final files = await (_pick ?? _system)(extensions.toList());
    try {
      return [
        for (final file in files)
          if (mimeTypes[file.extension?.toLowerCase()] case final mime?)
            (bytes: await file.readAsBytes(), name: file.name, mimeType: mime),
      ];
    } finally {
      await PickerCopies.instance.release([for (final f in files) f.path]);
    }
  }

  static Future<List<PlatformFile>> _system(List<String> extensions) =>
      FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: extensions,
      );
}
