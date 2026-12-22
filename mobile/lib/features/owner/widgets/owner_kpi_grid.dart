import 'package:flutter/material.dart';

import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';

class const OwnerKpi({
  required final String label,
  required final String value,
  final Color? color,
  final IconData? icon,
  final Color iconColor = HomeColors.muted,
  final VoidCallback? onTap,
}) {}

/// Chiffres sur deux colonnes à filets : la dernière cellule d'un nombre impair
/// occupe toute la ligne ; chaque cellule peut ouvrir un écran.
class const OwnerKpiGrid({super.key, required final List<OwnerKpi> items})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final pair = items.skip(i).take(2).toList();
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _Cell(item: pair[0])),
              if (pair.length > 1) ...[
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: SpColors.line,
                ),
                Expanded(child: _Cell(item: pair[1])),
              ],
            ],
          ),
        ),
      );
    }
    return RegGroup(children: rows);
  }
}

class const _Cell({required final OwnerKpi item}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 6,
            children: [
              Expanded(
                child: Text(
                  item.label,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w500,
                    color: HomeColors.muted,
                  ),
                ),
              ),
              if (item.icon case final icon?)
                ExcludeSemantics(
                  child: Icon(icon, size: 16, color: item.iconColor),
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
                fontSize: 20,
                height: 28 / 20,
                fontWeight: FontWeight.w600,
                color: item.color ?? HomeColors.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
    final onTap = item.onTap;
    if (onTap == null) return content;
    return Semantics(
      button: true,
      label: '${item.label} ${item.value}',
      excludeSemantics: true,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}
