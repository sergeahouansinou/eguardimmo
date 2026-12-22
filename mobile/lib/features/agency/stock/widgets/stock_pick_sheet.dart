import 'package:flutter/material.dart';

import '../../ui/ag_icons.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';

class const StockPick<T>({
  required final T value,
  required final String label,
  final Widget? leading,
}) {}

/// Feuille de choix exclusif à liste fermée (catégorie, unité).
Future<T?> showStockPickSheet<T>(
  BuildContext context, {
  required String title,
  required List<StockPick<T>> options,
  required T selected,
}) => showAgSheet<T>(
  context,
  builder: (sheet) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AgSheetHeader(title: title),
      Flexible(
        child: SingleChildScrollView(
          child: AgSheetGroup(
            children: [
              for (final option in options)
                _PickRow<T>(
                  option: option,
                  selected: option.value == selected,
                  onTap: () => Navigator.of(sheet).pop(option.value),
                ),
            ],
          ),
        ),
      ),
    ],
  ),
);

class const _PickRow<T>({
  required final StockPick<T> option,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: option.label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            spacing: 12,
            children: [
              ?option.leading,
              Expanded(child: Text(option.label, style: AgText.body)),
              Opacity(
                opacity: selected ? 1 : 0,
                child: const Icon(
                  AgIcons.check,
                  size: 18,
                  color: AgColors.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
