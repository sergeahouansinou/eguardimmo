import 'package:flutter/material.dart';

import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';

class const MemberAction({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  final bool danger = false,
});

/// Liste d'actions d'une fiche (`.lst` + `.li`) : icône, libellé, chevron.
class const MemberActionList({
  super.key,
  required final List<MemberAction> actions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AgReg(
      padded: false,
      children: [for (final action in actions) _Row(action: action)],
    );
  }
}

class const _Row({required final MemberAction action}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = action.danger ? AgC.error : AgC.text;
    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: action.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                Icon(
                  action.icon,
                  size: 20,
                  color: action.danger ? AgC.error : AgC.muted,
                ),
                Expanded(
                  child: Text(
                    action.label,
                    style: AgText.title.copyWith(
                      fontWeight: FontWeight.w500,
                      color: color,
                    ),
                  ),
                ),
                const Icon(AgIcons.chevronRight, size: 14, color: AgC.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
