import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'app_logger.dart';

typedef DirectoriesLookup = Future<List<Directory>> Function();

/// Copies que les sélecteurs de fichiers et de photos déposent dans le bac à
/// sable de l'application : effacées dès la lecture, et à la déconnexion.
/// Rien n'est supprimé hors de ces dossiers temporaires.
class PickerCopies({
  final DirectoriesLookup _directories = _sandboxDirectories,
  final Future<void> Function() _clearPlugin = _clearFilePicker,
  final AppLogger _logger = const AppLogger(),
}) {
  static PickerCopies instance = PickerCopies();

  static final RegExp _pickerEntry = RegExp(
    r'^(file_picker$|flutter_file_picker$|image_picker|scaled_|'
    r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})',
    caseSensitive: false,
  );

  Future<void> release(Iterable<String?> paths) async {
    await _attempt(() async {
      final roots = await _roots();
      for (final path in paths.nonNulls) {
        _discard(path, roots);
      }
    });
    await purge();
  }

  Future<void> purge() async {
    await _attempt(_clearPlugin);
    await _attempt(() async {
      for (final root in await _roots()) {
        for (final entity in Directory(root).listSync(followLinks: false)) {
          final name = entity.path.split(Platform.pathSeparator).last;
          if (_pickerEntry.hasMatch(name)) entity.deleteSync(recursive: true);
        }
      }
    });
  }

  Future<List<String>> _roots() async => [
    for (final directory in await _directories())
      if (directory.existsSync()) directory.resolveSymbolicLinksSync(),
  ];

  // Les liens sont résolus des deux côtés : iOS désigne le même dossier par
  // /var et /private/var, et un « .. » ne doit pas faire sortir du bac à sable.
  void _discard(String path, List<String> roots) {
    final file = File(path);
    if (!file.existsSync()) return;
    final parent = file.parent.resolveSymbolicLinksSync();
    final inside = roots.any(
      (root) =>
          parent == root || parent.startsWith('$root${Platform.pathSeparator}'),
    );
    if (inside) file.deleteSync();
  }

  Future<void> _attempt(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error, stack) {
      _logger.error('Copie temporaire non effacée', error: error, stack: stack);
    }
  }

  static bool get _mobile => Platform.isAndroid || Platform.isIOS;

  static Future<List<Directory>> _sandboxDirectories() async => [
    if (_mobile) ...[await getTemporaryDirectory(), Directory.systemTemp],
  ];

  static Future<void> _clearFilePicker() async {
    if (_mobile) await FilePicker.clearTemporaryFiles();
  }
}
