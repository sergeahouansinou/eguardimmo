import '../../../core/utils/json_reader.dart';

/// Collègue de l'organisation, destinataire d'un fil interne
/// (`GET …/conversations/recipients`).
class const TeamRecipient({
  required final String id,
  required final String name,
  required final String role,
}) {
  static const _roleLabels = {
    'owner': 'Propriétaire du compte',
    'admin': 'Administrateur',
    'manager': 'Gestionnaire',
    'accountant': 'Comptable',
  };

  factory TeamRecipient.fromJson(Map<String, Object?> json) => TeamRecipient(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'name'),
    role: Json.string(json, 'role'),
  );

  String get roleLabel => _roleLabels[role] ?? role;

  @override
  bool operator ==(Object other) => other is TeamRecipient && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Fils non lus par type (`GET …/conversations/unread`) ; 0 quand le rôle ou
/// le type d'organisation ne permet pas la lecture.
class const UnreadCounts({
  required final int internal,
  required final int tenant,
  required final int owner,
}) {
  factory UnreadCounts.fromJson(Map<String, Object?> json) => UnreadCounts(
    internal: Json.integer(json, 'internal'),
    tenant: Json.integer(json, 'tenant'),
    owner: Json.integer(json, 'owner'),
  );

  int of(String kindWire) => switch (kindWire) {
    'internal' => internal,
    'tenant' => tenant,
    'owner' => owner,
    _ => 0,
  };
}
