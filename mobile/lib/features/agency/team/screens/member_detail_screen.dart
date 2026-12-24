import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_empty.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/team_enums.dart';
import '../models/team_member.dart';
import '../viewmodels/team_viewmodel.dart';
import '../widgets/access_summary.dart';
import '../widgets/member_action_list.dart';
import '../widgets/member_presentation.dart';
import '../widgets/member_summary.dart';
import '../widgets/profile_sheet.dart';
import '../widgets/rights_gate.dart';
import '../widgets/team_actions.dart';

const _offIcon = IconData(0xf785, fontFamily: 'AuthIcons');
const _onIcon = IconData(0xf49a, fontFamily: 'AuthIcons');
const _emptyIcon = IconData(0xf447, fontFamily: 'AuthIcons');

/// Planche 166 : fiche d'un collaborateur, rôle, accès et actions.
class const MemberDetailScreen({super.key, required final String memberId})
    extends StatefulWidget {
  @override
  State<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState() extends State<MemberDetailScreen> {
  String? _removedName;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeamViewModel>();
    return AgPage(
      title: 'Collaborateur',
      onBack: () => _back(context),
      children: [
        AsyncBody<TeamRoster>(
          skeleton: SkeletonKind.detail,
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, roster) => switch (roster.byId(widget.memberId)) {
            final member? => _Detail(
              member: member,
              viewModel: viewModel,
              onRemoved: () => setState(() => _removedName = member.fullName),
            ),
            null => _Gone(name: _removedName, onBack: () => _back(context)),
          },
        ),
      ],
    );
  }

  void _back(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed<Object?, Object?>(RouteName.agencyTeam);
    }
  }
}

class const _Gone({
  required final String? name,
  required final VoidCallback onBack,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 8,
      children: [
        AgEmpty(
          icon: _emptyIcon,
          title: name == null ? 'Membre introuvable' : 'Collaborateur retiré',
          message: name == null
              ? 'Ce membre ne fait plus partie de l’équipe.'
              : '$name n’a plus accès à l’agence.',
        ),
        AgTextButton(label: 'Retour aux collaborateurs', onPressed: onBack),
      ],
    );
  }
}

class const _Detail({
  required final TeamMember member,
  required final TeamViewModel viewModel,
  required final VoidCallback onRemoved,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final actions = TeamActions(context, viewModel);
    final canAlter = context.canManageTeam && member.canChangeRole;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        MemberIdentity(member: member),
        if (member.isActive && member.twoFactor == TwoFactorState.disabled)
          TwoFactorAlert(member: member),
        MemberFacts(member: member),
        const AgSection(title: 'Rôle'),
        RoleCard(
          role: member.role,
          onChange: canAlter && !member.isInvited
              ? () => actions.changeRole(member)
              : null,
        ),
        const AgSection(title: 'Accès'),
        RightsGate(
          builder: (context, matrix) => AccessCard(
            matrix: matrix,
            role: member.role,
            onCustomize: canAlter
                ? () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.agencyMemberAccess,
                    arguments: ResourceArgs(member.id),
                  )
                : null,
          ),
        ),
        if (member.isSelf || canAlter)
          MemberActionList(
            actions: [
              if (member.isSelf)
                MemberAction(
                  icon: AgIcons.edit,
                  label: 'Modifier mon profil',
                  onTap: () => _editProfile(context),
                ),
              if (canAlter && member.isInvited) ...[
                MemberAction(
                  icon: AgIcons.send,
                  label: 'Renvoyer l’invitation',
                  onTap: () => actions.resend(member),
                ),
                MemberAction(
                  icon: AgIcons.trash,
                  label: 'Annuler l’invitation',
                  danger: true,
                  onTap: () async {
                    if (await actions.cancelInvitation(member)) onRemoved();
                  },
                ),
              ],
              if (canAlter && member.isActive)
                MemberAction(
                  icon: _offIcon,
                  label: 'Désactiver le collaborateur',
                  onTap: () => actions.deactivate(member),
                ),
              if (canAlter && member.isDisabled)
                MemberAction(
                  icon: _onIcon,
                  label: 'Réactiver le collaborateur',
                  onTap: () => actions.reactivate(member),
                ),
              if (canAlter && !member.isInvited)
                MemberAction(
                  icon: AgIcons.trash,
                  label: 'Retirer de l’agence',
                  danger: true,
                  onTap: () async {
                    if (await actions.remove(member)) onRemoved();
                  },
                ),
            ],
          ),
      ],
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final saved = await showProfileSheet(context, viewModel, member);
    if (saved && context.mounted) agToast(context, 'Profil enregistré');
  }
}
