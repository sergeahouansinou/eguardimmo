import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_empty.dart';
import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/role_matrix.dart';
import '../models/team_member.dart';
import '../viewmodels/team_viewmodel.dart';
import '../widgets/access_sheet.dart';
import '../widgets/access_summary.dart';
import '../widgets/member_avatar.dart';
import '../widgets/member_presentation.dart';
import '../widgets/rights_gate.dart';
import '../widgets/role_presentation.dart';

/// Planche 172 : accès d'un collaborateur ; la feuille de personnalisation
/// s'ouvre d'emblée comme sur la planche.
class const MemberAccessScreen({super.key, required final String memberId})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeamViewModel>();
    return AgPage(
      title: 'Collaborateur',
      children: [
        AsyncBody<TeamRoster>(
          skeleton: SkeletonKind.detail,
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, roster) => switch (roster.byId(memberId)) {
            final member? => RightsGate(
              builder: (context, matrix) =>
                  _Summary(member: member, matrix: matrix),
            ),
            null => const AgEmpty(
              title: 'Membre introuvable',
              message: 'Ce membre ne fait plus partie de l’équipe.',
            ),
          },
        ),
      ],
    );
  }
}

class const _Summary({
  required final TeamMember member,
  required final RoleMatrix matrix,
}) extends StatefulWidget {
  @override
  State<_Summary> createState() => _SummaryState();
}

class _SummaryState() extends State<_Summary> {
  bool get _editable =>
      widget.matrix.canManageTeam && widget.member.canChangeRole;

  @override
  void initState() {
    super.initState();
    if (_editable) WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  void _open() {
    if (!mounted) return;
    showAccessSheet(context, matrix: widget.matrix, role: widget.member.role);
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final matrix = widget.matrix;
    final count = matrix.accessCount(member.role.wire);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          spacing: 12,
          children: [
            MemberAvatar(initials: member.initials),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(member.fullName, style: AgText.title),
                  Text(
                    member.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AgText.caption,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: AgBadges(
                      badges: [
                        AgBadge(
                          label: member.role.label,
                          tone: member.role.tone,
                        ),
                        AgBadge(label: member.status.label, tone: AgTone.ok),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const AgSection(title: 'Accès'),
        AgCard(
          gap: 0,
          children: [
            AgKv(label: 'Droits du rôle', value: '$count accès'),
            AgKv(label: 'Accès accordés', value: '$count accès'),
            AgKv(label: 'Périmètre', value: member.scopeLabel, ruled: false),
            if (_editable)
              AgTextButton(
                label: 'Personnaliser les accès',
                icon: customizeIcon,
                expanded: true,
                onPressed: _open,
              ),
          ],
        ),
      ],
    );
  }
}
