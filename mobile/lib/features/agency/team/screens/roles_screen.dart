import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/role_matrix.dart';
import '../models/team_enums.dart';
import '../widgets/access_sheet.dart';
import '../widgets/rights_gate.dart';
import '../widgets/role_presentation.dart';

const _noCustomIcon = IconData(0xf48c, fontFamily: 'AuthIcons');

/// Planche 170 : gestion des rôles. Le serveur n'a que quatre rôles système.
class const RolesScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final canManage = context.canManageTeam;
    return AgPage(
      title: 'Gestion des rôles',
      actions: [
        if (canManage)
          AgIconButton(
            icon: AgIcons.plus,
            label: 'Nouveau rôle',
            color: AgC.accent,
            size: 24,
            onPressed: () =>
                Navigator.pushNamed<Object?>(context, RouteName.agencyRoleForm),
          ),
      ],
      children: [
        const AgSection(title: 'Rôles système'),
        RightsGate(
          builder: (context, matrix) => AgReg(
            children: [
              for (final role in MemberRole.values)
                _SystemRole(role: role, matrix: matrix),
            ],
          ),
        ),
        const AgSection(title: 'Rôles personnalisés'),
        const AgCard(
          alignment: CrossAxisAlignment.center,
          padding: EdgeInsets.all(20),
          children: [
            Icon(_noCustomIcon, size: 32, color: AgC.muted),
            Text('Aucun rôle personnalisé', style: AgText.title),
            Text(
              'Créez un rôle avec des accès sur mesure.',
              textAlign: TextAlign.center,
              style: AgText.caption,
            ),
          ],
        ),
      ],
    );
  }
}

class const _SystemRole({
  required final MemberRole role,
  required final RoleMatrix matrix,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        SizedBox.square(
          dimension: 36,
          child: Icon(role.icon, size: 18, color: role.tone.color),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(role.label, style: AgText.title),
                  const AgBadge(label: 'Système'),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 4),
                child: Text(role.description, style: AgText.caption),
              ),
              AgBadge(
                label: '${matrix.accessCount(role.wire)} accès',
                tone: role.tone,
              ),
            ],
          ),
        ),
        AgIconButton(
          icon: AgIcons.eye,
          label: 'Voir les accès du rôle ${role.label}',
          color: AgC.accentDark,
          onPressed: () =>
              showRoleAccessSheet(context, matrix: matrix, role: role),
        ),
      ],
    );
  }
}
