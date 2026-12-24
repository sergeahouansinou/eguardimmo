import 'team_enums.dart';
import 'team_member.dart';

enum InvitationStatus(final String label, final String emptyMessage) {
  pending('En attente', 'Aucune invitation en attente.'),
  accepted('Acceptée', 'Aucune invitation acceptée.'),
  expired('Expirée', 'Aucune invitation expirée.');

  String get tabLabel => switch (this) {
    pending => 'En attente',
    accepted => 'Acceptées',
    expired => 'Expirées',
  };
}

/// Invitation déduite d'un membre : le serveur n'expose pas d'invitations,
/// seulement `invited_at` (valable 7 jours) et le statut du membre.
class const TeamInvitation({
  required final TeamMember member,
  required final InvitationStatus status,
  required final DateTime sentAt,
  required final DateTime endsAt,
}) {
  static const validity = Duration(days: 7);

  static TeamInvitation? of(TeamMember member, DateTime now) {
    final sent = member.invitedAt;
    if (sent == null) return null;
    final limit = sent.add(validity);
    return switch (member.status) {
      MemberStatus.invited => TeamInvitation(
        member: member,
        status: limit.isAfter(now)
            ? InvitationStatus.pending
            : InvitationStatus.expired,
        sentAt: sent,
        endsAt: limit,
      ),
      MemberStatus.active || MemberStatus.disabled => TeamInvitation(
        member: member,
        status: InvitationStatus.accepted,
        sentAt: sent,
        endsAt: member.joinedAt ?? sent,
      ),
    };
  }

  String get id => member.id;
}

extension TeamInvitations on TeamRoster {
  List<TeamInvitation> invitations(DateTime now) =>
      [for (final member in members) ?TeamInvitation.of(member, now)]
        ..sort((a, b) => b.sentAt.compareTo(a.sentAt));

  int get seatsUsed => members.length;

  int get activeCount =>
      members.where((member) => member.status == MemberStatus.active).length;

  int get disabledCount =>
      members.where((member) => member.status == MemberStatus.disabled).length;

  int get invitedCount =>
      members.where((member) => member.status == MemberStatus.invited).length;

  int? get seatsFree {
    final limit = seatLimit;
    return limit == null ? null : (limit - seatsUsed).clamp(0, limit);
  }
}
