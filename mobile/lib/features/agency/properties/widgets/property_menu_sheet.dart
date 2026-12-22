import 'package:flutter/material.dart';

import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import 'lot_icons.dart';

enum PropertyMenuAction() {
  open,
  edit,
  units,
  gallery,
  listing,
}

Future<PropertyMenuAction?> showPropertyMenu(
  BuildContext context, {
  required String title,
  required bool canWrite,
}) => showAgSheet<PropertyMenuAction>(
  context,
  builder: (sheet) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Semantics(
          header: true,
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AgText.sheetTitle,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: AgSheetGroup(
          children: [
            AgSheetRow(
              icon: LotIcons.lots,
              label: 'Ouvrir la fiche',
              onTap: () => Navigator.of(sheet).pop(PropertyMenuAction.open),
            ),
            AgSheetRow(
              icon: LotIcons.annex,
              label: 'Lots du bien',
              onTap: () => Navigator.of(sheet).pop(PropertyMenuAction.units),
            ),
            AgSheetRow(
              icon: LotIcons.gallery,
              label: 'Galerie photos',
              onTap: () => Navigator.of(sheet).pop(PropertyMenuAction.gallery),
            ),
            AgSheetRow(
              icon: LotIcons.listing,
              label: 'Annonce',
              onTap: () => Navigator.of(sheet).pop(PropertyMenuAction.listing),
            ),
            if (canWrite)
              AgSheetRow(
                icon: LotIcons.edit,
                label: 'Modifier',
                onTap: () => Navigator.of(sheet).pop(PropertyMenuAction.edit),
              ),
          ],
        ),
      ),
    ],
  ),
);
