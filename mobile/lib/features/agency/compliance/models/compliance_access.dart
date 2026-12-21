import '../../../../core/utils/json_reader.dart';

/// Droit d'écriture sur les documents, lu dans la matrice de
/// `GET /org/{organisation}/roles`. Indication d'affichage : le serveur
/// refuse toute écriture non autorisée.
class const ComplianceAccess({required final bool write}) {
  static const _domain = 'documents';

  factory ComplianceAccess.fromJson(Map<String, Object?> json) {
    final role = Json.string(json, 'current_role');
    for (final entry in Json.list(json['domains'], 'domains')) {
      final domain = Json.object(entry, 'domaine');
      if (Json.string(domain, 'key') != _domain) continue;
      final level = Json.string(Json.child(domain, 'levels'), role);
      return ComplianceAccess(write: level == 'write');
    }
    throw const FormatException('Droits : domaine « documents » absent');
  }
}
