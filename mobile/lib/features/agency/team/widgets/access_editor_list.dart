import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_style.dart';
import '../models/role_groups.dart';
import '../models/role_matrix.dart';
import '../viewmodels/access_editor.dart';

const _cellWidth = 52.0;

/// Légende « Droits par module | Lire | Modifier » (`.lgd`).
class const AccessLegend({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: AgC.muted,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 10, 0),
      child: Row(
        children: [
          Expanded(child: Text('Droits par module', style: style)),
          SizedBox(
            width: _cellWidth,
            child: Text('Lire', textAlign: TextAlign.center, style: style),
          ),
          SizedBox(
            width: _cellWidth,
            child: Text('Modifier', textAlign: TextAlign.center, style: style),
          ),
        ],
      ),
    );
  }
}

/// Groupes de droits dépliables avec cases « Lire » et « Modifier ».
class const AccessEditorList({
  super.key,
  required final AccessEditorController controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          for (var i = 0; i < controller.groups.length; i++)
            _Group(
              group: controller.groups[i],
              open: controller.isOpen(i),
              controller: controller,
              onToggle: () => controller.toggleGroup(i),
            ),
        ],
      ),
    );
  }
}

class const _Group({
  required final RoleGroup group,
  required final bool open,
  required final AccessEditorController controller,
  required final VoidCallback onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final on = controller.groupCount(group);
    final total = group.domains.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Semantics(
          button: true,
          expanded: open,
          label: group.label,
          excludeSemantics: true,
          child: InkWell(
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    SizedBox.square(
                      dimension: 24,
                      child: Icon(group.icon, size: 16, color: AgC.accentDark),
                    ),
                    Expanded(child: Text(group.label, style: AgText.title)),
                    AgBadge(
                      label: '$on/$total',
                      tone: on == total
                          ? AgTone.ok
                          : on > 0
                          ? AgTone.warn
                          : AgTone.neutral,
                    ),
                    Icon(
                      open ? AgIcons.chevronUp : AgIcons.chevronDown,
                      size: 16,
                      color: AgC.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (open)
          for (final domain in group.domains)
            _DomainRow(domain: domain, controller: controller),
      ],
    );
  }
}

class const _DomainRow({
  required final RoleDomain domain,
  required final AccessEditorController controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final level = controller.levelOf(domain);
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        color: AgC.card,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: EgBrightness.pick(
            const Color(0xFFD9E1E3),
            EgTokens.darkBorderDefault,
          ),
        ),
      ),
      child: Row(
        spacing: 4,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text.rich(
                TextSpan(
                  text: domain.label,
                  children: [
                    if (domain.twoFactor)
                      TextSpan(
                        text: '  2FA',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AgC.accentDark,
                        ),
                      ),
                  ],
                ),
                style: const TextStyle(fontSize: 13, height: 17 / 13),
              ),
            ),
          ),
          _Cell(
            label: 'Lire : ${domain.label}',
            checked: level > 0,
            onTap: () => controller.toggleRead(domain),
          ),
          if (domain.modifiable)
            _Cell(
              label: 'Modifier : ${domain.label}',
              checked: level > 1,
              onTap: () => controller.toggleWrite(domain),
            )
          else
            SizedBox(
              width: _cellWidth,
              child: Center(
                child: Text('—', style: TextStyle(color: AgC.muted)),
              ),
            ),
        ],
      ),
    );
  }
}

class const _Cell({
  required final String label,
  required final bool checked,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: checked,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox(
          width: _cellWidth,
          height: 44,
          child: Center(child: AgCheck(checked: checked)),
        ),
      ),
    );
  }
}
