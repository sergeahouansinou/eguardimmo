import '../../../core/utils/json_reader.dart';
import '../../agency/team/models/team_enums.dart';

enum InvitationKind(final String wire, final String label) {
  team('team', 'Équipe'),
  owner('owner', 'Propriétaire'),
  tenant('tenant', 'Locataire');

  static InvitationKind parse(String wire) {
    for (final kind in values) {
      if (kind.wire == wire) return kind;
    }
    throw FormatException('Sorte d’invitation inconnue : « $wire »');
  }
}

/// Une invitation reçue, telle que la livre `GET /me/invitations`. Le jeton,
/// le code et l'adresse ne sont jamais dans la réponse.
class const ReceivedInvitation({
  required final String id,
  required final InvitationKind kind,
  required final String organizationName,
  required final String? inviterName,
  required final String? role,
  required final String scope,
  required final String? message,
  required final DateTime expiresAt,
  required final bool expired,
  required final bool requiresTwoFactor,
}) {
  factory ReceivedInvitation.fromJson(Map<String, Object?> json) {
    final message = Json.stringOrNull(json, 'message')?.trim();
    return ReceivedInvitation(
      id: Json.string(json, 'id'),
      kind: InvitationKind.parse(Json.string(json, 'kind')),
      organizationName: Json.string(Json.child(json, 'organization'), 'name'),
      inviterName: Json.stringOrNull(json, 'invited_by'),
      role: Json.stringOrNull(json, 'role'),
      scope: Json.string(json, 'scope'),
      message: message == null || message.isEmpty ? null : message,
      expiresAt: Json.date(json, 'expires_at'),
      expired: Json.boolean(json, 'expired'),
      requiresTwoFactor: Json.boolean(json, 'requires_two_factor'),
    );
  }

  bool get live => !expired;

  String get roleLabel => switch (kind) {
    InvitationKind.team => MemberRole.labelOf(role ?? ''),
    InvitationKind.owner => switch (role) {
      'holder' => 'Titulaire',
      'representative' => 'Représentant',
      'co_owner' => 'Co-indivisaire',
      _ => 'Propriétaire',
    },
    InvitationKind.tenant => 'Espace locataire',
  };
}

class const InvitationList({
  required final List<ReceivedInvitation> invitations,
  required final bool twoFactorEnabled,
}) {
  factory InvitationList.fromBody(Object? body) {
    final root = Json.object(body, 'invitations reçues');
    return InvitationList(
      invitations: [
        for (final item in Json.dataList(body, 'invitations reçues'))
          ReceivedInvitation.fromJson(Json.object(item, 'invitation')),
      ],
      twoFactorEnabled: Json.boolean(
        Json.child(root, 'meta'),
        'two_factor_enabled',
      ),
    );
  }

  bool get isEmpty => invitations.isEmpty;

  /// Rappel affiché tant qu'une invitation d'équipe encore valable exige la
  /// double authentification que le compte n'a pas.
  bool get needsTwoFactor =>
      !twoFactorEnabled &&
      invitations.any(
        (item) =>
            item.kind == InvitationKind.team &&
            item.live &&
            item.requiresTwoFactor,
      );

  InvitationList without(String id) => InvitationList(
    invitations: [
      for (final item in invitations)
        if (item.id != id) item,
    ],
    twoFactorEnabled: twoFactorEnabled,
  );
}

/// Réponse de `POST /me/invitations/{id}/acceptance`.
class const AcceptedInvitation({
  required final InvitationKind kind,
  required final String organizationId,
  required final String? role,
}) {
  factory AcceptedInvitation.fromBody(Object? body) {
    final data = Json.data(body, 'invitation acceptée');
    return AcceptedInvitation(
      kind: InvitationKind.parse(Json.string(data, 'kind')),
      organizationId: Json.string(data, 'organization_id'),
      role: Json.stringOrNull(data, 'role'),
    );
  }
}
