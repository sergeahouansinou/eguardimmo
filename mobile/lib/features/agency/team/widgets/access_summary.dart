import 'package:flutter/material.dart';

import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/role_matrix.dart';
import '../models/team_enums.dart';
import 'role_presentation.dart';

const customizeIcon = IconData(0xf6fe, fontFamily: 'AuthIcons');

/// Carte « Rôle » de la fiche : rôle courant, description et changement.
class const RoleCard({
  super.key,
  required final MemberRole role,
  final VoidCallback? onChange,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AgCard(
      children: [
        Row(
          children: [
            Expanded(child: Text(role.label, style: AgText.title)),
            if (onChange != null)
              AgTextButton(
                label: 'Changer',
                icon: AgIcons.edit,
                onPressed: onChange,
              ),
          ],
        ),
        Text(role.description, style: AgText.caption),
      ],
    );
  }
}

/// Carte « Accès » : droits accordés par le rôle, jauge et personnalisation.
class const AccessCard({
  super.key,
  required final RoleMatrix matrix,
  required final MemberRole role,
  final VoidCallback? onCustomize,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final count = matrix.accessCount(role.wire);
    final total = matrix.total;
    return AgCard(
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Droits accordés', style: AgText.caption),
            ),
            Text(
              '$count / $total',
              style: AgText.amount.copyWith(fontSize: 14),
            ),
          ],
        ),
        Semantics(
          label: '$count accès sur $total',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 6,
              child: ColoredBox(
                color: AgC.accentTint,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: total == 0 ? 0 : count / total,
                    child: const ColoredBox(color: AgC.accent),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (onCustomize != null)
          AgTextButton(
            label: 'Personnaliser les accès',
            icon: customizeIcon,
            expanded: true,
            onPressed: onCustomize,
          ),
      ],
    );
  }
}
