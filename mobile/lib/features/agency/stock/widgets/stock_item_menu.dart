import 'package:flutter/material.dart';

import '../../ui/ag_icons.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import 'stock_icons.dart';

enum StockItemAction() {
  edit,
  toggle,
}

Future<StockItemAction?> showStockItemMenu(
  BuildContext context, {
  required bool active,
}) => showAgSheet<StockItemAction>(
  context,
  builder: (sheetContext) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Row(
          label: 'Modifier',
          icon: StockIcons.edit,
          onTap: () => Navigator.of(sheetContext).pop(StockItemAction.edit),
        ),
        _Row(
          label: active ? 'Désactiver' : 'Activer',
          icon: active ? StockIcons.power : StockIcons.powerOn,
          onTap: () => Navigator.of(sheetContext).pop(StockItemAction.toggle),
        ),
        _Row(
          label: 'Fermer',
          icon: AgIcons.close,
          muted: true,
          onTap: () => Navigator.of(sheetContext).pop(),
        ),
      ],
    ),
  ),
);

class const _Row({
  required final String label,
  required final IconData icon,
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
