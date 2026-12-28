import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_search.dart';
import '../../org_ui/ag_style.dart';
import '../../org_ui/ag_tabs.dart';
import '../models/team_invitation.dart';
import '../models/team_member.dart';
import '../viewmodels/team_viewmodel.dart';
import '../widgets/invitations_panel.dart';
import '../widgets/members_panel.dart';
import '../widgets/rights_gate.dart';
import '../widgets/roles_panel.dart';
import '../widgets/team_actions.dart';
import '../widgets/team_root_page.dart';

const _tabLabels = ['Collaborateurs', 'Invitations', 'Rôles'];

/// Planche 165 : collaborateurs, invitations et rôles de l'agence.
class const TeamScreen({super.key}) extends StatefulWidget {
  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState() extends State<TeamScreen> {
  int _tab = 0;
  int _segment = 0;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeamViewModel>();
    final canManage = context.canManageTeam;
    final roster = viewModel.state.dataOrNull;
    final onMembers = _tab == 0;
    return TeamRootPage(
      title: 'Collaborateurs',
      onRefresh: () async {
        await viewModel.load();
      },
      actions: [
        if (onMembers && canManage)
          AgIconButton(
            icon: AgIcons.person,
            label: 'Nouveau collaborateur',
            color: AgC.accent,
            size: 24,
            onPressed: () =>
                openTeamRoute(context, viewModel, RouteName.agencyMemberNew),
          ),
        if (_tab == 1 && canManage)
          AgIconButton(
            icon: AgIcons.plus,
            label: 'Inviter par e-mail',
            color: AgC.accent,
            size: 24,
            onPressed: () =>
                openTeamRoute(context, viewModel, RouteName.agencyInvite),
          ),
      ],
      titleTrailing: onMembers && roster != null
          ? AgStatusSelect(
              labels: [
                'Actifs (${roster.activeCount})',
                'Inactifs (${roster.disabledCount})',
              ],
              selected: _segment,
              semanticLabel: 'Filtrer par statut',
              onSelected: (value) => setState(() => _segment = value),
            )
          : null,
      tabs: AgTabs(
        labels: _tabLabels,
        selected: _tab,
        semanticLabel: 'Rubriques de l’équipe',
        onSelected: (value) => setState(() => _tab = value),
      ),
      children: [
        if (_tab == 2)
          const RolesPanel()
        else
          AsyncBody<TeamRoster>(
            skeleton: SkeletonKind.list,
            state: viewModel.state,
            onRetry: viewModel.load,
            builder: (context, roster) => _tab == 0
                ? MembersPanel(
                    roster: roster,
                    viewModel: viewModel,
                    active: _segment == 0,
                    canManage: canManage,
                  )
                : InvitationsPanel(
                    invitations: roster.invitations(
                      context.read<AppClock>().now(),
                    ),
                    viewModel: viewModel,
                    canManage: canManage,
                    onAll: () => openTeamRoute(
                      context,
                      viewModel,
                      RouteName.agencyInvitations,
                    ),
                  ),
          ),
      ],
    );
  }
}
