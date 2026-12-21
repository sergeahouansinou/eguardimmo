import '../../../../core/utils/json_reader.dart';

/// Droits de rapports, lus dans la matrice de `GET /org/{organisation}/roles`.
/// Indication d'affichage : le serveur refuse toute action non autorisée.
class const ReportsAccess({
  required final String role,
  required final bool prepare,
  required final bool publish,
  required final bool canExport,
}) {
  static const _writeLevels = {'write', 'write_two_factor'};
  static const _domains = {
    'reporting',
    'reporting_publish',
    'reporting_export',
  };
  static const _attestationRoles = {'owner', 'admin', 'manager'};

  static const readOnly = ReportsAccess(
    role: '',
    prepare: false,
    publish: false,
    canExport: false,
  );

  factory ReportsAccess.fromJson(Map<String, Object?> json) {
    final role = Json.string(json, 'current_role');
    final levels = <String, String>{};
    for (final entry in Json.list(json['domains'], 'domains')) {
      final domain = Json.object(entry, 'domaine');
      final key = Json.string(domain, 'key');
      if (!_domains.contains(key)) continue;
      levels[key] = Json.string(Json.child(domain, 'levels'), role);
    }
    return ReportsAccess(
      role: role,
      prepare: _writeLevels.contains(levels['reporting']),
      publish: _writeLevels.contains(levels['reporting_publish']),
      canExport: _writeLevels.contains(levels['reporting_export']),
    );
  }

  bool get canIssueAttestations => _attestationRoles.contains(role);
}
