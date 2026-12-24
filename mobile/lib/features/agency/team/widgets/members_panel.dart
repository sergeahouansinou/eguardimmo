import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../org_ui/ag_empty.dart';
import '../../org_ui/ag_reg.dart';
import '../models/team_enums.dart';
import '../models/team_member.dart';
import '../viewmodels/team_viewmodel.dart';
import 'member_card.dart';
import 'member_presentation.dart';
import 'team_actions.dart';

const _peopleIcon = IconData(0xf47c, fontFamily: 'AuthIcons');

/// Liste des collaborateurs actifs ou désactivés (onglet « Collaborateurs »).
class const MembersPanel({
  super.key,
  required final TeamRoster roster,
  required final TeamViewModel viewModel,
  required final bool active,
  required final bool canManage,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final wanted = active ? MemberStatus.active : MemberStatus.disabled;
    final shown = [
      for (final member in roster.members)
        if (member.status == wanted) member,
    ];
    final actions = TeamActions(context, viewModel);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        AgNote(text: seatsSentence(roster)),
        if (shown.isEmpty)
          AgEmpty(
            icon: _peopleIcon,
            title: 'Aucun collaborateur',
            message: active
                ? 'Aucun collaborateur actif pour le moment.'
                : 'Aucun collaborateur inactif pour le moment.',
          )
        else
          AgReg(
            children: [
              for (final member in shown)
                MemberCard(
                  member: member,
                  onOpen: () => openTeamRoute(
                    context,
                    viewModel,
                    RouteName.agencyMember,
                    arguments: ResourceArgs(member.id),
                  ),
                  onChangeRole: _canAlter(member) && member.isActive
                      ? () => actions.changeRole(member)
                      : null,
                  onRemove: _canAlter(member) && member.isActive
                      ? () => actions.remove(member)
                      : null,
                  onReactivate: _canAlter(member) && member.isDisabled
                      ? () => actions.reactivate(member)
                      : null,
                ),
            ],
          ),
      ],
    );
  }

  bool _canAlter(TeamMember member) => canManage && member.canChangeRole;
}
