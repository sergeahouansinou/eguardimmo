import 'package:flutter/material.dart';

import 'planche_frame.dart';
import 'planche_style.dart';

/// Indicateur `.kpi` : libellé de 12/16, valeur de 20/28 (24/32 si `big`).
class const PlancheKpi({
  super.key,
  required final String label,
  required final String value,
  final PlancheTone? tone,
  final bool big = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label : $value',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              label,
              style: PlancheText.t2.copyWith(fontWeight: FontWeight.w500),
            ),
            Text(
              value,
              style: PlancheText.t1.copyWith(
                fontSize: big ? 24 : 20,
                height: (big ? 32 : 28) / (big ? 24 : 20),
                color: tone?.color ?? PlancheColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Groupe d'indicateurs `.kg` : grille de deux colonnes cadrée, filets de 1 px ;
/// un dernier indicateur isolé occupe toute la largeur.
class const PlancheKpiGroup({super.key, required final List<PlancheKpi> items})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final second = i + 1 < items.length ? items[i + 1] : null;
      if (i > 0) rows.add(const _Rule());
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: items[i]),
              if (second != null) ...[const _VRule(), Expanded(child: second)],
            ],
          ),
        ),
      );
    }
    return PlancheFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }
}

class const _Rule() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox(height: 1, child: ColoredBox(color: PlancheColors.line)),
  );
}

class const _VRule() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox(width: 1, child: ColoredBox(color: PlancheColors.line)),
  );
}
