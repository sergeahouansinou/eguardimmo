import '../../../../core/utils/json_reader.dart';

/// Droit d'écriture sur la bibliothèque, lu dans la matrice servie par
/// `GET /org/{organisation}/roles`. Indication d'affichage : le serveur
/// applique le droit à chaque requête.
class const DocumentsAccess({
  required final String role,
  required final bool write,
}) {
  static const _writeLevels = {'write', 'write_two_factor'};

  factory DocumentsAccess.fromJson(Map<String, Object?> json) {
    final role = Json.string(json, 'current_role');
    for (final entry in Json.list(json['domains'], 'domains')) {
      final domain = Json.object(entry, 'domaine');
      if (Json.string(domain, 'key') != 'documents') continue;
      final level = Json.child(domain, 'levels')[role];
      return DocumentsAccess(role: role, write: _writeLevels.contains(level));
    }
    throw const FormatException('Droits : domaine « documents » absent');
  }
}
