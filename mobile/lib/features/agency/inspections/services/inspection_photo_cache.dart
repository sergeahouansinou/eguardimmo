import 'dart:collection';
import 'dart:typed_data';

/// Copie mémoire, bornée, des photos d'éléments : jamais écrite sur disque.
/// Elle sert l'aperçu des vignettes et la rédaction du PDF de clôture.
class InspectionPhotoCache({final int maxBytes = defaultMaxBytes}) {
  static const defaultMaxBytes = 48 * 1024 * 1024;
  static final InspectionPhotoCache shared = InspectionPhotoCache();

  final LinkedHashMap<String, Uint8List> _entries = LinkedHashMap();
  int _bytes = 0;

  int get length => _entries.length;

  Uint8List? get(String organization, String photoId) {
    final key = '$organization/$photoId';
    final value = _entries.remove(key);
    if (value != null) _entries[key] = value;
    return value;
  }

  void put(String organization, String photoId, Uint8List bytes) {
    if (bytes.length > maxBytes) return;
    final key = '$organization/$photoId';
    final previous = _entries.remove(key);
    if (previous != null) _bytes -= previous.length;
    _entries[key] = bytes;
    _bytes += bytes.length;
    while (_bytes > maxBytes && _entries.isNotEmpty) {
      _bytes -= _entries.remove(_entries.keys.first)!.length;
    }
  }

  void clear() {
    _entries.clear();
    _bytes = 0;
  }
}
