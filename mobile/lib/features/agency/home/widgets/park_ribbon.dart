import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';
import '../models/home_blocks.dart';

Color _color(ParkState state) => switch (state) {
  ParkState.upToDate => AgColors.accent,
  ParkState.expected => AgColors.warningDark,
  ParkState.late => AgColors.error,
};

/// Une cellule par bien (au plus [maxCells]) : couleur selon l'état du loyer,
/// un toucher affiche le bien dans la ligne d'information.
class const ParkRibbon({
  super.key,
  required final List<ParkCell> cells,
  final int maxCells = 40,
}) extends StatefulWidget {
  @override
  State<ParkRibbon> createState() => _ParkRibbonState();
}

class _ParkRibbonState() extends State<ParkRibbon> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final cells = widget.cells.take(widget.maxCells).toList();
    final selected = _selected;
    final picked = selected != null && selected < cells.length
        ? cells[selected]
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 3,
          children: [
            for (var i = 0; i < cells.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == selected,
                  label: '${cells[i].name}, ${cells[i].state.label}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selected = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Opacity(
                        opacity: selected == null || selected == i ? 1 : .45,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: _color(cells[i].state),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const SizedBox(height: 22),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            picked == null
                ? 'Touchez un segment pour voir le bien.'
                : '${picked.name} · ${picked.state.label}',
            style: AgText.of(
              12,
              16,
              weight: FontWeight.w500,
              color: AgColors.text2,
            ),
          ),
        ),
      ],
    );
  }
}
