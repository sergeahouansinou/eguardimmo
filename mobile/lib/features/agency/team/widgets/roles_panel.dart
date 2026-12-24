import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/team_enums.dart';
import 'rights_gate.dart';
import 'role_presentation.dart';

/// Une ligne de rôle (`.rc`) : icône teintée, libellé, description, nombre
/// d'accès.
class const RoleRow({
  super.key,
  required final MemberRole role,
  required final int count,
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
              Text(role.label, style: AgText.title),
              Text(role.shortDescription, style: AgText.caption),
            ],
          ),
        ),
        AgBadge(label: '$count accès', tone: role.tone),
      ],
    );
  }
}

/// Onglet « Rôles » : les rôles du serveur et leur nombre d'accès.
class const RolesPanel({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        RightsGate(
          builder: (context, matrix) => AgReg(
            children: [
              for (final role in MemberRole.values)
                RoleRow(role: role, count: matrix.accessCount(role.wire)),
            ],
          ),
        ),
        AgTextButton(
          label: 'Gérer les rôles et leurs accès',
          icon: const IconData(0xf6fe, fontFamily: 'AuthIcons'),
          expanded: true,
          onPressed: () =>
              Navigator.pushNamed<Object?>(context, RouteName.agencyRoles),
        ),
      ],
    );
  }
}
