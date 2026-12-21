import '../../../core/services/attachment_picker.dart';
import '../../../core/utils/formatters.dart';

/// Limites du serveur (≤ 5 fichiers de 10 Mio, PDF ou image JPEG, PNG,
/// WebP) vérifiées avant l'envoi pour ne pas téléverser en vain.
abstract final class AttachmentRules() {
  static const maxFiles = 5;
  static const maxBytes = 10 * 1024 * 1024;

  static String? problem(List<PickedAttachment> files) {
    if (files.length > maxFiles) {
      return 'Cinq pièces jointes au plus par message.';
    }
    for (final file in files) {
      if (file.bytes.length > maxBytes) {
        return '« ${file.name} » dépasse ${Formatters.fileSize(maxBytes)}.';
      }
    }
    return null;
  }
}
