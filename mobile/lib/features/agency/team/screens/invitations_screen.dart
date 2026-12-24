import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_empty.dart';
import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_search.dart';
import '../../org_ui/ag_style.dart';
import '../models/team_invitation.dart';
import '../models/team_member.dart';
import '../viewmodels/team_viewmodel.dart';
import '../widgets/invitations_panel.dart';
import '../widgets/rights_gate.dart';
import '../widgets/team_actions.dart';

/// Planche 168 : toutes les invitations, par statut.
class const InvitationsScreen({super.key}) extends StatefulWidget {
  @override
  State<InvitationsScreen> createState() => _InvitationsScreenState();
}

class _InvitationsScreenState() extends State<InvitationsScreen> {
  InvitationStatus _status = InvitationStatus.pending;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeamViewModel>();
    final canManage = context.canManageTeam;
    return AgPage(
      title: 'Invitations',
      actions: [
        if (canManage)
          AgIconButton(
            icon: AgIcons.plus,
            label: 'Inviter un collaborateur',
            color: AgC.accent,
            size: 24,
            onPressed: () =>
                openTeamRoute(context, viewModel, RouteName.agencyInvite),
          ),
      ],
      children: [
        AsyncBody<TeamRoster>(
          skeleton: SkeletonKind.list,
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, roster) {
            final all = roster.invitations(context.read<AppClock>().now());
            final shown = [
              for (final invitation in all)
                if (invitation.status == _status) invitation,
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                AgSection(
                  title: 'Invitations',
                  rule: false,
                  trailing: AgStatusSelect(
                    semanticLabel: 'Filtrer par statut',
                    labels: [
                      for (final status in InvitationStatus.values)
                        '${status.tabLabel} (${_count(all, status)})',
                    ],
                    selected: _status.index,
                    onSelected: (index) => setState(
                      () => _status = InvitationStatus.values[index],
                    ),
                  ),
                ),
                if (shown.isEmpty)
                  AgEmpty(
                    title: 'Aucune invitation',
                    message: _status.emptyMessage,
                  )
                else
                  InvitationList(
                    invitations: shown,
                    viewModel: viewModel,
                    canManage: canManage,
                    compact: false,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  int _count(List<TeamInvitation> all, InvitationStatus status) =>
      all.where((invitation) => invitation.status == status).length;
}
