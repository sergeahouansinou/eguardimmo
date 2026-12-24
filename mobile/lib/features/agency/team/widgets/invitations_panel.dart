import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_empty.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/team_invitation.dart';
import '../viewmodels/team_viewmodel.dart';
import 'invitation_card.dart';
import 'team_actions.dart';
import 'trailing_link.dart';

/// Registre d'invitations avec ses actions (renvoyer, annuler, voir la fiche).
class const InvitationList({
  super.key,
  required final List<TeamInvitation> invitations,
  required final TeamViewModel viewModel,
  required final bool canManage,
  required final bool compact,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final actions = TeamActions(context, viewModel);
    return AgReg(
      children: [
        for (final invitation in invitations)
          InvitationCard(
            key: ValueKey(invitation.id),
            invitation: invitation,
            compact: compact,
            onResend:
                canManage && invitation.status != InvitationStatus.accepted
                ? () => actions.resend(invitation.member)
                : null,
            onCancel: canManage && invitation.status == InvitationStatus.pending
                ? () => actions.cancelInvitation(invitation.member)
                : null,
            onView: invitation.status == InvitationStatus.accepted
                ? () => openTeamRoute(
                    context,
                    viewModel,
                    RouteName.agencyMember,
                    arguments: ResourceArgs(invitation.id),
                  )
                : null,
          ),
      ],
    );
  }
}

/// Onglet « Invitations » de l'écran racine : envoi, invitations en attente
/// ou expirées, accès à la liste complète.
class const InvitationsPanel({
  super.key,
  required final List<TeamInvitation> invitations,
  required final TeamViewModel viewModel,
  required final bool canManage,
  required final VoidCallback onAll,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final open = [
      for (final invitation in invitations)
        if (invitation.status != InvitationStatus.accepted) invitation,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (canManage)
          AgTextButton(
            label: 'Inviter par e-mail',
            icon: AgIcons.send,
            expanded: true,
            onPressed: () =>
                openTeamRoute(context, viewModel, RouteName.agencyInvite),
          ),
        if (open.isEmpty)
          const AgEmpty(title: 'Aucune invitation en attente')
        else
          InvitationList(
            invitations: open,
            viewModel: viewModel,
            canManage: canManage,
            compact: true,
          ),
        TrailingLink(label: 'Toutes les invitations', onPressed: onAll),
      ],
    );
  }
}
