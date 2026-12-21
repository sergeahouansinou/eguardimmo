import 'package:dio/dio.dart';

import '../../../core/services/attachment_picker.dart';

/// Corps multipart d'un message avec pièces jointes : un champ `attachments[]`
/// par fichier, comme l'attend le serveur.
FormData messageForm(
  Map<String, String> fields,
  List<PickedAttachment> attachments,
) {
  final form = FormData();
  for (final entry in fields.entries) {
    form.fields.add(MapEntry(entry.key, entry.value));
  }
  for (final file in attachments) {
    form.files.add(
      MapEntry(
        'attachments[]',
        MultipartFile.fromBytes(
          file.bytes,
          filename: file.name,
          contentType: DioMediaType.parse(file.mimeType),
        ),
      ),
    );
  }
  return form;
}
