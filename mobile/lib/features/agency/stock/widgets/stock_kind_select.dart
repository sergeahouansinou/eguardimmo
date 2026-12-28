import 'package:flutter/material.dart';

import '../../ui/ag_form.dart';
import '../models/movement_kind.dart';
import 'stock_icons.dart';
import 'stock_pick_sheet.dart';
import 'stock_select_row.dart';
import 'stock_tones.dart';

class const StockKindSelect({
  super.key,
  required final MovementKind selected,
  required final ValueChanged<MovementKind> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AgFormGroup(
    children: [
      AgFieldBlock(
        label: 'Type de mouvement',
        child: StockSelectRow(
          text: selected.label,
          leading: Icon(
            StockIcons.kind(selected),
            size: 17,
            color: selected.bar,
          ),
          onTap: () async {
            final picked = await showStockPickSheet<MovementKind>(
              context,
              title: 'Type de mouvement',
              selected: selected,
              options: [
                for (final kind in MovementKind.values)
                  StockPick(
                    value: kind,
                    label: kind.label,
                    leading: Icon(
                      StockIcons.kind(kind),
                      size: 17,
                      color: kind.bar,
                    ),
                  ),
              ],
            );
            if (picked != null) onSelected(picked);
          },
        ),
      ),
    ],
  );
}
