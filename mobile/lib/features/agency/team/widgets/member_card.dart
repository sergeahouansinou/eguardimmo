import 'package:flutter/material.dart';

import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_style.dart';
import '../models/team_member.dart';
import 'member_avatar.dart';
import 'member_presentation.dart';
import 'role_pill.dart';

/// Ligne d'un collaborateur (`.mc`) : initiales, identité, rôle, date et
/// actions. Les actions n'apparaissent que si leur rappel est fourni.
class const MemberCard({
  super.key,
  required final TeamMember member,
  required final VoidCallback onOpen,
  final VoidCallback? onChangeRole,
  final VoidCallback? onRemove,
  final VoidCallback? onReactivate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Semantics(
          button: true,
          label: 'Fiche de ${member.fullName}',
          excludeSemantics: true,
          child: InkWell(
            onTap: onOpen,
            child: MemberAvatar(
              initials: member.initials,
              size: 40,
              fontSize: 13,
              radius: 10,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: onOpen,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: member.fullName,
                        children: [
                          if (member.isSelf)
                            const TextSpan(text: ' · vous', style: AgText.tiny),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgText.title,
                    ),
                    Text(
                      member.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgText.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              RolePill(
                role: member.role,
                onTap: onChangeRole,
                semanticLabel: 'Changer le rôle de ${member.fullName}',
              ),
            ],
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 112),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 2,
            children: [
              Text(
                member.sinceNote,
                textAlign: TextAlign.end,
                style: member.isDisabled
                    ? AgText.tiny.copyWith(color: AgC.error)
                    : AgText.tiny,
              ),
              if (onRemove != null)
                _RemoveButton(name: member.fullName, onPressed: onRemove!),
              if (onReactivate != null)
                AgTextButton(label: 'Réactiver', onPressed: onReactivate),
            ],
          ),
        ),
      ],
    );
  }
}

class const _RemoveButton({
  required final String name,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Retirer $name',
      child: Semantics(
        button: true,
        label: 'Retirer $name',
        excludeSemantics: true,
        child: Material(
          color: AgC.errorTint,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onPressed,
            child: const SizedBox.square(
              dimension: 36,
              child: Icon(AgIcons.trash, size: 16, color: AgC.error),
            ),
          ),
        ),
      ),
    );
  }
}
