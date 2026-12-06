import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

typedef SharePresenter = Future<void> Function(ShareParams params);

/// Remet un fichier reçu de l'API à la feuille de partage du système.
/// La copie disque est effacée dès la fermeture de la feuille, et toute copie
/// laissée par un partage interrompu l'est au partage suivant.
class FileSharer({
  final Future<Directory> Function() _temporaryDirectory =
      getTemporaryDirectory,
  final SharePresenter? _present,
}) {
  static const folderName = 'partages';
  static final RegExp _unsafe = RegExp(r'[^A-Za-z0-9._-]');

  static String safeName(String name) {
    final cleaned = name
        .replaceAll(_unsafe, '_')
        .replaceFirst(RegExp(r'^\.+'), '');
    return cleaned.isEmpty ? 'document' : cleaned;
  }

  Future<void> share(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    Rect? origin,
  }) async {
    final root = Directory('${(await _temporaryDirectory()).path}/$folderName');
    if (root.existsSync()) await root.delete(recursive: true);
    final folder = await (await root.create(recursive: true)).createTemp();
    try {
      final file = File('${folder.path}/${safeName(fileName)}');
      await file.writeAsBytes(bytes, flush: true);
      await (_present ?? _systemSheet)(
        ShareParams(
          files: [XFile(file.path, mimeType: mimeType)],
          sharePositionOrigin: origin,
        ),
      );
    } finally {
      if (folder.existsSync()) await folder.delete(recursive: true);
    }
  }

  static Future<void> _systemSheet(ShareParams params) =>
      SharePlus.instance.share(params);
}
