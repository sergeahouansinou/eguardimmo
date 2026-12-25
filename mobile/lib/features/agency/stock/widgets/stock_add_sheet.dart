import 'package:flutter/material.dart';

import '../../ui/ag_glyph.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import '../models/movement_kind.dart';
import 'stock_icons.dart';

sealed class const StockAddChoice();

final class const NewItem() extends StockAddChoice;

final class const NewMovement(final MovementKind kind) extends StockAddChoice;

Future<StockAddChoice?> showStockAddSheet(BuildContext context) =>
    showAgSheet<StockAddChoice>(
      context,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Row(
              label: 'Nouvel article',
              icon: AgGlyph(AgGlyphs.box, size: 20, color: AgColors.accent),
              onTap: () => Navigator.of(sheetContext).pop(const NewItem()),
            ),
            for (final choice in _movements)
              _Row(
                label: choice.$2,
                icon: Icon(
                  StockIcons.kind(choice.$1),
                  size: 20,
                  color: choice.$3,
                ),
                onTap: () =>
                    Navigator.of(sheetContext).pop(NewMovement(choice.$1)),
              ),
            _Row(
              label: 'Fermer',
              muted: true,
              icon: Icon(AgIcons.close, size: 20, color: AgColors.muted),
              onTap: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    );

List<(MovementKind, String, Color)> get _movements => [
  (MovementKind.entry, 'Nouvelle entrée', AgColors.accent),
  (MovementKind.exit, 'Nouvelle sortie', AgColors.error),
  (MovementKind.adjust, 'Ajustement', AgColors.warning),
];

class const _Row({
  required final String label,
  required final Widget icon,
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
              icon,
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
