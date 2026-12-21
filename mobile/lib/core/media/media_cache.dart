import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

/// Cache à deux niveaux des images protégées : mémoire (les plus récemment
/// utilisées d'abord) puis disque privé de l'application. Il n'accueille que
/// des images déjà vérifiées ; il est vidé à chaque changement de compte.
class MediaCache({
  final int memoryLimitBytes = defaultMemoryBytes,
  final int diskLimitBytes = defaultDiskBytes,
  final Future<Directory> Function() _baseDirectory = getTemporaryDirectory,
}) {
  static const defaultMemoryBytes = 24 * 1024 * 1024;
  static const defaultDiskBytes = 96 * 1024 * 1024;
  static const folderName = 'medias';

  final LinkedHashMap<String, Uint8List> _memory = LinkedHashMap();
  int _memoryBytes = 0;
  Directory? _folder;

  int get memoryEntries => _memory.length;
  int get memoryBytes => _memoryBytes;

  Uint8List? peek(String key) {
    final bytes = _memory.remove(key);
    if (bytes != null) _memory[key] = bytes;
    return bytes;
  }

  Future<Uint8List?> read(String key) async {
    final cached = peek(key);
    if (cached != null) return cached;
    try {
      final file = File(await _pathOf(key));
      if (!file.existsSync()) return null;
      final bytes = await file.readAsBytes();
      await file.setLastModified(DateTime.now());
      _remember(key, bytes);
      return bytes;
    } on FileSystemException {
      return null;
    }
  }

  Future<void> write(String key, Uint8List bytes, {bool toDisk = true}) async {
    _remember(key, bytes);
    if (!toDisk || bytes.length > diskLimitBytes ~/ 4) return;
    try {
      await File(await _pathOf(key)).writeAsBytes(bytes, flush: true);
      await _trimDisk();
    } on FileSystemException {
      return;
    }
  }

  Future<void> remove(String key) async {
    final bytes = _memory.remove(key);
    if (bytes != null) _memoryBytes -= bytes.length;
    try {
      final file = File(await _pathOf(key));
      if (file.existsSync()) await file.delete();
    } on FileSystemException {
      return;
    }
  }

  void clearMemory() {
    _memory.clear();
    _memoryBytes = 0;
  }

  Future<void> clear() async {
    clearMemory();
    try {
      final folder = await _directory();
      if (folder.existsSync()) await folder.delete(recursive: true);
      _folder = null;
    } on FileSystemException {
      return;
    }
  }

  void _remember(String key, Uint8List bytes) {
    final previous = _memory.remove(key);
    if (previous != null) _memoryBytes -= previous.length;
    if (bytes.length > memoryLimitBytes) return;
    _memory[key] = bytes;
    _memoryBytes += bytes.length;
    while (_memoryBytes > memoryLimitBytes && _memory.isNotEmpty) {
      final oldest = _memory.keys.first;
      _memoryBytes -= _memory.remove(oldest)!.length;
    }
  }

  Future<Directory> _directory() async {
    final known = _folder;
    if (known != null && known.existsSync()) return known;
    final base = await _baseDirectory();
    return _folder = await Directory('${base.path}/$folderName')
        .create(recursive: true);
  }

  Future<String> _pathOf(String key) async =>
      '${(await _directory()).path}/${sha256.convert(key.codeUnits)}';

  Future<void> _trimDisk() async {
    final files = [
      for (final entity in (await _directory()).listSync())
        if (entity is File) (file: entity, stat: entity.statSync()),
    ];
    var total = files.fold<int>(0, (sum, f) => sum + f.stat.size);
    if (total <= diskLimitBytes) return;
    files.sort((a, b) => a.stat.modified.compareTo(b.stat.modified));
    for (final f in files) {
      if (total <= diskLimitBytes) break;
      total -= f.stat.size;
      await f.file.delete();
    }
  }
}
