import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/attachment_picker.dart';
import '../../../../core/services/photo_picker.dart';
import '../../models/pro_draft.dart';
import '../../models/pro_enums.dart';

/// Choix d'une pièce sur l'appareil : un fichier (image ou PDF) pour la pièce
/// d'identité et le document d'existence, une image de la photothèque pour la
/// photo et le logo. Null quand la personne annule.
Future<ProFile?> pickProDocument(
  BuildContext context,
  ProDocument document,
) async {
  if (document.pdf) {
    final picked = await context.read<AttachmentPicker>().pick();
    if (picked.isEmpty) return null;
    final first = picked.first;
    return (bytes: first.bytes, name: first.name, mimeType: first.mimeType);
  }
  final photo = await context.read<PhotoPicker>().pick(PhotoSource.gallery);
  if (photo == null) return null;
  return (
    bytes: photo.bytes,
    name: photo.name,
    mimeType: _imageType(photo.name),
  );
}

String _imageType(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}
