import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';
import '../models/team_enums.dart';
import '../models/team_invitation.dart';
import '../models/team_member.dart';

String plural(int count, String one, String many) =>
    '$count ${count > 1 ? many : one}';

String dayOf(DateTime date) => Formatters.dateLong(date.toLocal());

String dayAndHour(DateTime date) =>
    DateFormat('d MMM yyyy, HH:mm', Formatters.locale).format(date.toLocal());

extension MemberPresentation on TeamMember {
  String get initials {
    final letters = [firstName, lastName]
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .map((part) => part.substring(0, 1).toUpperCase())
        .join();
    return letters.isEmpty ? '?' : letters;
  }

  String get scopeLabel => wholeAgency ? 'Tous les biens' : 'Biens choisis';

  bool get isActive => status == MemberStatus.active;

  bool get isDisabled => status == MemberStatus.disabled;

  bool get isInvited => status == MemberStatus.invited;

  String get sinceNote => switch (status) {
    MemberStatus.disabled => 'accès désactivé',
    _ =>
      joinedAt == null
          ? 'invitation en attente'
          : 'depuis le ${dayOf(joinedAt!).replaceAll(' ', '\u00a0')}',
  };
}

extension InvitationPresentation on TeamInvitation {
  String get when => switch (status) {
    InvitationStatus.pending =>
      'Envoyée le ${dayOf(sentAt)}, valable jusqu’au ${dayOf(endsAt)}',
    InvitationStatus.accepted =>
      'Envoyée le ${dayOf(sentAt)}, acceptée le ${dayOf(endsAt)}',
    InvitationStatus.expired =>
      'Envoyée le ${dayOf(sentAt)}, expirée le ${dayOf(endsAt)}',
  };
}

String seatsSentence(TeamRoster roster) {
  final active = roster.activeCount;
  final limit = roster.seatLimit;
  final waiting = roster.invitedCount;
  final head = limit == null
      ? 'Votre formule : ${plural(active, 'collaborateur actif', 'collaborateurs actifs')}'
      : 'Votre formule : ${plural(active, 'collaborateur actif', 'collaborateurs actifs')} sur $limit';
  final parts = [
    head,
    plural(waiting, 'invitation en attente', 'invitations en attente'),
    if (roster.disabledCount > 0)
      '${plural(roster.disabledCount, 'accès désactivé', 'accès désactivés')} '
          '(compté dans les places)',
  ];
  final free = roster.seatsFree;
  final tail = free == null
      ? 'Places illimitées.'
      : free == 0
      ? 'Aucune place disponible.'
      : '${plural(free, 'place disponible', 'places disponibles')}.';
  return '${parts.join(', ')}. $tail';
}

String seatsUsedSentence(TeamRoster roster) {
  final limit = roster.seatLimit;
  if (limit == null) return 'Votre formule : places illimitées.';
  final free = roster.seatsFree ?? 0;
  return 'Votre formule : ${roster.seatsUsed} places sur $limit utilisées, '
      '${free == 0 ? 'aucune place disponible' : plural(free, 'disponible', 'disponibles')}.';
}
