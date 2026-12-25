import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../../../../core/services/file_rejected_exception.dart';
import '../../../../../core/services/picker_copies.dart';

typedef PickedDocument = ({Uint8List bytes, String name});

/// Choix d'un PDF sur l'appareil (devis, facture). Le serveur relit le
/// contenu réel ; on refuse ici ce qui ne peut pas être accepté (taille,
/// signature) pour éviter un envoi voué à l'échec.
class const DocumentPicker() {
  static const maxBytes = 10 * 1024 * 1024;
  static const tooLarge = 'Ce fichier dépasse 10 Mo.';
  static const notPdf = 'Choisissez un fichier PDF.';

  static DocumentPicker instance = const DocumentPicker();

  Future<PickedDocument?> pickPdf() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (file == null) return null;
    try {
      final size = await file.length();
      if (size != null && size > maxBytes) {
        throw const FileRejectedException(tooLarge);
      }
      return check(await file.readAsBytes(), file.name);
    } finally {
      await PickerCopies.instance.release([file.path]);
    }
  }

  static PickedDocument check(Uint8List bytes, String name) {
    if (bytes.length > maxBytes) throw const FileRejectedException(tooLarge);
    final isPdf =
        bytes.length > 4 && String.fromCharCodes(bytes.take(4)) == '%PDF';
    if (!isPdf) throw const FileRejectedException(notPdf);
    return (bytes: bytes, name: name);
  }
}
