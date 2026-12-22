import 'package:flutter/material.dart';

import 'planche_badge.dart';
import 'planche_icons.dart';
import 'planche_style.dart';

class const PlancheKpi({
  required final String label,
  required final String value,
  final PlancheTone? tone,
  final IconData? icon,
}) {}

/// Grille de chiffres (`.kg`, `.kg3`) : cadre blanc, filets de 1 px entre les
/// cases, [columns] colonnes (2 ou 3) ; une dernière case seule s'étale.
class const PlancheKpiGrid({
  super.key,
  required final List<PlancheKpi> items,
  final int columns = 2,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rows = <List<PlancheKpi>>[
      for (var i = 0; i < items.length; i += columns)
        items.sublist(
          i,
          i + columns > items.length ? items.length : i + columns,
        ),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PlancheColors.line,
        borderRadius: BorderRadius.circular(PlancheLayout.radius),
        border: Border.all(color: PlancheColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(PlancheLayout.radius - 1),
        child: Column(
          spacing: 1,
          children: [
            for (final row in rows)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 1,
                  children: [
                    for (final item in row)
                      Expanded(
                        child: _Cell(item: item, big: columns == 2),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class const _Cell({required final PlancheKpi item, required final bool big})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '${item.label} : ${item.value}',
      excludeSemantics: true,
      child: Container(
        color: PlancheColors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 4,
          children: [
            Row(
              spacing: 6,
              children: [
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.label.copyWith(
                      color: PlancheColors.muted,
                    ),
                  ),
                ),
                if (item.icon != null)
                  Icon(
                    item.icon,
                    size: 16,
                    color: item.tone?.iconColor ?? PlancheColors.muted,
                  ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                item.value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: big ? 20 : 18,
                  height: 28 / 20,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: item.tone?.foreground ?? PlancheColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const PlancheExpressItem({
  required final IconData icon,
  required final String label,
  required final VoidCallback? onTap,
}) {}

/// Barre « Remplir plus vite » (`.xp`) : actions d'accélération côte à côte
/// (scan, dictée, dernier saisi) et, une fois l'une appliquée, son message
/// avec « Annuler » ([message] et [onUndo]).
class const PlancheExpressBar({
  super.key,
  required final List<PlancheExpressItem> items,
  final String? message,
  final VoidCallback? onUndo,
  final String semanticLabel = 'Remplir plus vite',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: PlancheColors.white,
          borderRadius: BorderRadius.circular(PlancheLayout.radius),
          border: Border.all(color: PlancheColors.border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(PlancheLayout.radius - 1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0)
                        const VerticalDivider(
                          width: 1,
                          color: PlancheColors.line,
                        ),
                      Expanded(child: _ExpressButton(item: items[i])),
                    ],
                  ],
                ),
              ),
              if (message != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: PlancheColors.line)),
                  ),
                  child: Row(
                    spacing: 8,
                    children: [
                      const Icon(
                        PlancheIcons.checkCircleFill,
                        size: 16,
                        color: PlancheColors.okDark,
                      ),
                      Expanded(
                        child: Text(
                          message!,
                          style: PlancheText.t2.copyWith(
                            color: PlancheColors.text2,
                          ),
                        ),
                      ),
                      if (onUndo != null)
                        Semantics(
                          button: true,
                          child: InkWell(
                            onTap: onUndo,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: 32,
                                minWidth: 44,
                              ),
                              child: const Center(
                                child: Text(
                                  'Annuler',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: PlancheColors.accentDark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _ExpressButton({required final PlancheExpressItem item})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: item.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 62),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                Icon(item.icon, size: 21, color: PlancheColors.accentDark),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 14 / 12,
                      fontWeight: FontWeight.w600,
                      color: PlancheColors.accentDark,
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
}
