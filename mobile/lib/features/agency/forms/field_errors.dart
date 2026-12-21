/// Erreurs de champ renvoyées par le serveur (422), clés en notation pointée.
class const FieldErrors([final Map<String, List<String>> _byKey = const {}]) {
  static const none = FieldErrors();

  bool get isEmpty => _byKey.isEmpty;

  String? of(String key) {
    final messages = _byKey[key];
    return messages == null || messages.isEmpty ? null : messages.first;
  }

  /// Les erreurs dont la clé n'est portée par aucun champ affiché.
  String? unclaimed(Set<String> shown) {
    for (final entry in _byKey.entries) {
      if (!shown.contains(entry.key) && entry.value.isNotEmpty) {
        return entry.value.first;
      }
    }
    return null;
  }
}
