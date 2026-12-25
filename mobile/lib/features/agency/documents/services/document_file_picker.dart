import 'package:file_picker/file_picker.dart';

import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/services/picker_copies.dart';
import '../models/deposit_models.dart';
import '../models/document_file_rules.dart';

typedef PlatformPick = Future<PlatformFile?> Function();

/// Sélecteur de fichiers du système : la taille est contrôlée avant la
/// lecture, pour ne jamais charger en mémoire un fichier trop gros.
class DocumentFilePicker({final PlatformPick? pick}) {
  Future<PickedDocument?> pickDocument() async {
    final file = await (pick ?? _system)();
    if (file == null) return null;
    try {
      final size = await file.length();
      if (size != null && size > DocumentFileRules.maxBytes) {
        throw FileRejectedException(DocumentFileRules.tooLarge(size));
      }
      return PickedDocument(bytes: await file.readAsBytes(), name: file.name);
    } finally {
      await PickerCopies.instance.release([file.path]);
    }
  }

  static Future<PlatformFile?> _system() => FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: DocumentFileRules.allowedExtensions,
  );
}
