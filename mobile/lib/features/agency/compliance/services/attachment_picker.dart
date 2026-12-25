import 'package:file_picker/file_picker.dart';

import '../../../../core/services/picker_copies.dart';
import '../models/attachment.dart';

/// Choix d'un fichier dans le stockage du téléphone. Les octets sont lus ici
/// puis contrôlés par [Attachment.inspect] avant tout envoi. Null quand la
/// personne annule.
abstract interface class AttachmentFilePicker() {
  Future<Attachment?> pick();
}

/// Sélecteur utilisé par les écrans ; seuls les tests le remplacent (le
/// sélecteur système ne s'ouvre pas sous `flutter test`).
AttachmentFilePicker attachmentFilePicker = const SystemAttachmentPicker();

class const SystemAttachmentPicker() implements AttachmentFilePicker {
  static const extensions = ['pdf', 'jpg', 'jpeg', 'png', 'webp'];

  @override
  Future<Attachment?> pick() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: extensions,
    );
    if (file == null) return null;
    try {
      return Attachment.inspect(await file.readAsBytes(), file.name);
    } finally {
      await PickerCopies.instance.release([file.path]);
    }
  }
}
