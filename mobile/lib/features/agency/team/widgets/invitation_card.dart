import 'package:flutter/material.dart';

import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_style.dart';
import '../models/team_invitation.dart';
import 'member_presentation.dart';

const _mailIcon = IconData(0xf423, fontFamily: 'AuthIcons');

AgTone _tone(InvitationStatus status) => switch (status) {
  InvitationStatus.pending => AgTone.warn,
  InvitationStatus.accepted => AgTone.ok,
  InvitationStatus.expired => AgTone.error,
};

/// Invitation d'un registre (`.mc`) : adresse, rôle, statut, dates et actions.
/// [compact] est la version de l'onglet « Invitations » (icône ronde, actions
/// à côté de la date).
class const InvitationCard({
  super.key,
  required final TeamInvitation invitation,
  final bool compact = false,
  final VoidCallback? onResend,
  final VoidCallback? onCancel,
  final VoidCallback? onView,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final member = invitation.member;
    final tone = _tone(invitation.status);
    final actions = [
      if (onResend != null)
        AgTextButton(label: 'Renvoyer', onPressed: onResend),
      if (onCancel != null)
        AgTextButton(label: 'Annuler', danger: true, onPressed: onCancel),
      if (onView != null)
        AgTextButton(label: 'Voir la fiche', onPressed: onView),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            SizedBox.square(
              dimension: compact ? 24 : 38,
              child: Icon(
                _mailIcon,
                size: compact ? 16 : 18,
                color: tone.color,
              ),
            ),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AgText.title,
                  ),
                  Text(
                    '${member.fullName} · ${member.role.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AgText.caption,
                  ),
                ],
              ),
            ),
            Flexible(
              child: AgBadge(label: invitation.status.label, tone: tone),
            ),
          ],
        ),
        if (compact)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(invitation.when, style: AgText.tiny),
              Wrap(children: actions),
            ],
          )
        else ...[
          Text(invitation.when, style: AgText.tiny),
          if (actions.isNotEmpty)
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
        ],
      ],
    );
  }
}
