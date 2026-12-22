import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../../profiles/models/app_profile.dart';
import '../../utils/workspace_labels.dart';
import 'space_thumb.dart';

/// Ligne `.ws` de la feuille « Espaces de travail » : miniature, nom, détail,
/// étiquette de rôle. L'espace actif est cerclé de teal et coché ; une agence
/// suspendue reste visible, verrouillée.
class const SpaceChoiceRow({
  super.key,
  required final AppProfile profile,
  required final bool active,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final locked = profile.suspended;
    final tone = _tone(profile);
    final status = locked ? ', suspendue' : (active ? ', espace actif' : '');
    return PlancheTappable(
      onTap: onTap,
      minWidth: 0,
      minHeight: 0,
      fill: true,
      focusRadius: 0,
      selected: active,
      semanticLabel:
          '${profile.label}, ${WorkspaceLabels.badge(profile)}$status',
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        foregroundDecoration: active
            ? BoxDecoration(border: Border.all(color: PlancheColors.accent))
            : null,
        color: active
            ? PlancheColors.selected
            : (pressed ? PlancheColors.pressed : PlancheColors.white),
        child: Row(
          spacing: 10,
          children: [
            const SpaceThumb(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.t1.copyWith(fontSize: 13),
                  ),
                  Text(
                    WorkspaceLabels.subtitle(profile),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.t3,
                  ),
                  const SizedBox(height: 3),
                  PlancheBadgeRow(
                    badges: [
                      PlancheBadge(
                        label: WorkspaceLabels.badge(profile),
                        tone: tone,
                      ),
                      if (locked)
                        const PlancheBadge(
                          label: 'Suspendue',
                          tone: PlancheTone.danger,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            ExcludeSemantics(
              child: Icon(
                locked
                    ? PlancheIcons.lockFill
                    : (active
                          ? PlancheIcons.checkmarkCircleFill
                          : PlancheIcons.chevronRight),
                size: 20,
                color: locked
                    ? PlancheColors.error
                    : (active ? PlancheColors.okDark : PlancheColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static PlancheTone _tone(AppProfile profile) {
    final role = profile.role;
    if (profile.organization != null) {
      return role == 'owner' || role == 'admin'
          ? PlancheTone.ok
          : PlancheTone.info;
    }
    return switch (profile.kind) {
      ProfileKind.traveler => PlancheTone.neutral,
      ProfileKind.tenant => PlancheTone.info,
      ProfileKind.owner || ProfileKind.agency => PlancheTone.ok,
    };
  }
}
