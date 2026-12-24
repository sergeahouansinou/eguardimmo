import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';
import '../models/movement_kind.dart';
import 'stock_icons.dart';
import 'stock_tones.dart';

/// Choix du type de mouvement : pastilles blanches à contour, teintées de la
/// couleur du type quand elles sont choisies.
class const StockKindChips({
  super.key,
  required final MovementKind selected,
  required final ValueChanged<MovementKind> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Semantics(
      container: true,
      label: 'Type de mouvement',
      child: SizedBox(
        height: 38,
        child: OverflowBox(
          maxWidth: width,
          child: SizedBox(
            width: width,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: MovementKind.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, i) {
                final kind = MovementKind.values[i];
                return _Chip(
                  kind: kind,
                  selected: kind == selected,
                  onTap: () => onSelected(kind),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class const _Chip({
  required final MovementKind kind,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tone = kind.bar;
    return Semantics(
      button: true,
      selected: selected,
      label: kind.label,
      excludeSemantics: true,
      child: Material(
        color: selected ? tone.withValues(alpha: .15) : AgColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? tone : AgColors.control,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          onTap: onTap,
          child: SizedBox(
            height: 36,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Icon(StockIcons.kind(kind), size: 17, color: tone),
                  Text(
                    kind.label,
                    style: AgText.of(
                      13,
                      18,
                      weight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: tone,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
