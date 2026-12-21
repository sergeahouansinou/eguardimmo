import 'dart:typed_data';

import '../services/api_client.dart';
import '../services/file_rejected_exception.dart';
import '../utils/image_header.dart';
import 'media_cache.dart';

/// Point d'accès unique aux images et aux documents protégés. Les images
/// passent par le cache (jamais partagé entre deux comptes) ; les documents,
/// plus sensibles, ne sont jamais mis en cache sur disque.
class MediaRepository(final ApiClient _api, final MediaCache _cache) {
  static const maxDocumentBytes = 25 * 1024 * 1024;
  static const unreadableImage = FileRejectedException.unreadableImage;

  String? _scope;
  final Map<String, Future<Uint8List>> _pending = {};

  String? get scope => _scope;

  /// Lie le cache au compte connecté ; un autre compte, ou aucun, le vide.
  void bind(String? userId) {
    if (userId == _scope) return;
    _scope = userId;
    _pending.clear();
    _cache.clear();
  }

  Uint8List? peekImage(String path) =>
      _scope == null ? null : _cache.peek(_key(path));

  Future<Uint8List> image(String path) {
    final scope = _scope;
    if (scope == null) {
      return Future.error(const FileRejectedException(unreadableImage));
    }
    final key = _key(path);
    return _pending[key] ??= _loadImage(path, key).whenComplete(() {
      _pending.remove(key);
    });
  }

  Future<void> forget(String path) async {
    if (_scope != null) await _cache.remove(_key(path));
  }

  Future<DownloadedFile> document(String path) => _api.fetchFile(
    path,
    maxBytes: maxDocumentBytes,
    allowedContentTypes: null,
  );

  Future<Uint8List> _loadImage(String path, String key) async {
    final cached = await _cache.read(key);
    if (cached != null && ImageHeaders.displayable(cached)) return cached;
    final bytes = await _api.download(path);
    if (!ImageHeaders.displayable(bytes)) {
      throw const FileRejectedException(unreadableImage);
    }
    await _cache.write(key, bytes);
    return bytes;
  }

  String _key(String path) => '$_scope|$path';
}
