import '../../../core/utils/json_reader.dart';

enum TransferStatus(final String wire) {
  pending('pending'),
  accepted('accepted'),
  refused('refused'),
  cancelled('cancelled'),
  expired('expired');

  static TransferStatus parse(String wire) {
    for (final status in values) {
      if (status.wire == wire) return status;
    }
    throw FormatException('Statut de transfert inconnu : « $wire »');
  }
}

enum TransferViewer(final String wire) {
  recipient('recipient'),
  owner('owner');

  static TransferViewer parse(String wire) {
    for (final viewer in values) {
      if (viewer.wire == wire) return viewer;
    }
    throw FormatException('Rôle de lecteur inconnu : « $wire »');
  }
}

class const TransferParty({
  required final String name,
  required final String email,
}) {
  factory TransferParty.fromJson(Map<String, Object?> json) => TransferParty(
    name: Json.string(json, 'name'),
    email: Json.string(json, 'email'),
  );
}

/// Transfert de propriété d'une agence tel que le serveur le décrit. Le
/// serveur décide de `status` (l'expiration y est déjà appliquée) et de
/// `canRespond` : l'écran ne recalcule ni l'un ni l'autre.
class const OwnershipTransfer({
  required final String id,
  required final TransferStatus status,
  required final TransferViewer viewer,
  required final bool canRespond,
  required final String organizationId,
  required final String organizationName,
  required final TransferParty from,
  required final TransferParty to,
  final String? reason,
  final String? refusalReason,
  required final DateTime initiatedAt,
  required final DateTime expiresAt,
  final DateTime? respondedAt,
}) {
  factory OwnershipTransfer.fromJson(Map<String, Object?> json) {
    final organization = Json.child(json, 'organization');
    return OwnershipTransfer(
      id: Json.string(json, 'id'),
      status: TransferStatus.parse(Json.string(json, 'status')),
      viewer: TransferViewer.parse(Json.string(json, 'viewer')),
      canRespond: Json.boolean(json, 'can_respond'),
      organizationId: Json.string(organization, 'id'),
      organizationName: Json.string(organization, 'name'),
      from: TransferParty.fromJson(Json.child(json, 'from')),
      to: TransferParty.fromJson(Json.child(json, 'to')),
      reason: Json.stringOrNull(json, 'reason'),
      refusalReason: Json.stringOrNull(json, 'refusal_reason'),
      initiatedAt: Json.date(json, 'initiated_at'),
      expiresAt: Json.date(json, 'expires_at'),
      respondedAt: Json.dateOrNull(json, 'responded_at'),
    );
  }

  bool get isPending => status == TransferStatus.pending;
}
