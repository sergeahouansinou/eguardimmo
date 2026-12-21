import '../../../../core/utils/json_reader.dart';

/// Droits de l'utilisateur sur les mandats, lus dans la matrice servie par
/// `GET /org/{organisation}/roles`. Une indication d'affichage : le serveur
/// applique les droits à chaque requête.
class const MandatesAccess({
  required final bool write,
  required final bool documents,
  required final bool defaults,
}) {
  static const _writeLevels = {'prepare', 'write'};

  factory MandatesAccess.fromJson(Map<String, Object?> json) {
    final role = Json.string(json, 'current_role');
    final levels = <String, String>{};
    for (final entry in Json.list(json['domains'], 'domains')) {
      final domain = Json.object(entry, 'domaine');
      final key = Json.string(domain, 'key');
      if (key != 'mandates' &&
          key != 'mandate_documents' &&
          key != 'mandate_defaults') {
        continue;
      }
      levels[key] = Json.string(Json.child(domain, 'levels'), role);
    }
    return MandatesAccess(
      write: _writeLevels.contains(levels['mandates']),
      documents: _writeLevels.contains(levels['mandate_documents']),
      defaults: _writeLevels.contains(levels['mandate_defaults']),
    );
  }
}
