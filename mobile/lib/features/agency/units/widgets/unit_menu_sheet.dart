import 'package:flutter/material.dart';

import '../../ui/ag_icons.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import 'ag_extra_icons.dart';

enum UnitMenuAction() {
  edit,
  property,
  lease,
  archive,
  restore,
}

Future<UnitMenuAction?> showUnitMenu(
  BuildContext context, {
  required String title,
  required bool canWrite,
  required bool canLease,
  required bool archived,
}) => showAgSheet<UnitMenuAction>(
  context,
  builder: (sheetContext) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Semantics(
          header: true,
          child: Text(title, style: AgText.sheetTitle),
        ),
      ),
      if (canWrite)
        MenuRow(
          icon: AgExtraIcons.edit,
          label: 'Modifier',
          onTap: () => Navigator.of(sheetContext).pop(UnitMenuAction.edit),
        ),
      MenuRow(
        icon: AgExtraIcons.building,
        label: 'Voir la propriété',
        onTap: () => Navigator.of(sheetContext).pop(UnitMenuAction.property),
      ),
      if (canWrite && canLease)
        MenuRow(
          icon: AgExtraIcons.lease,
          label: 'Créer un bail',
          onTap: () => Navigator.of(sheetContext).pop(UnitMenuAction.lease),
        ),
      if (canWrite)
        MenuRow(
          icon: AgExtraIcons.archive,
          label: archived ? 'Restaurer' : 'Archiver',
          onTap: () => Navigator.of(sheetContext)
              .pop(archived ? UnitMenuAction.restore : UnitMenuAction.archive),
        ),
      MenuRow(
        icon: AgIcons.close,
        label: 'Fermer',
        muted: true,
        onTap: () => Navigator.of(sheetContext).pop(),
      ),
    ],
  ),
);

class const MenuRow({
  super.key,
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  final bool muted = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            spacing: 12,
            children: [
              Icon(icon, size: 20, color: AgColors.muted),
              Expanded(
                child: Text(
                  label,
                  style: AgText.of(
                    15,
                    20,
                    color: muted ? AgColors.text2 : AgColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
