import 'package:flutter/material.dart';

import '../../org_ui/ag_style.dart';
import '../models/team_enums.dart';
import 'role_presentation.dart';

/// Pastille de rôle (`.rb`) ; avec [onTap], un crayon invite à le changer.
class const RolePill({
  super.key,
  required final MemberRole role,
  final VoidCallback? onTap,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final pill = Container(
      constraints: const BoxConstraints(minHeight: 22),
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: role.pillBackground,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Flexible(
            child: Text(
              role.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: role.tone.color,
              ),
            ),
          ),
          if (onTap != null)
            Icon(AgIcons.edit, size: 11, color: role.tone.color),
        ],
      ),
    );
    if (onTap == null) return pill;
    return Semantics(
      button: true,
      label: semanticLabel ?? 'Changer le rôle',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: pill,
          ),
        ),
      ),
    );
  }
}
