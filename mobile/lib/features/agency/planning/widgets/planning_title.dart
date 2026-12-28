import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

class const PlanningTitle({
  super.key,
  required final String title,
  final PlancheTitleSize size = PlancheTitleSize.normal,
  final VoidCallback? onAdd,
  final String addTooltip = 'Ajouter',
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final side = PlanchePageScope.sideOf(context, PlancheLayout.gutter);
    return Padding(
      padding: EdgeInsets.fromLTRB(side, 2, side, 6),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Row(
              spacing: 2,
              children: [
                Flexible(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: size.style,
                    ),
                  ),
                ),
                if (onAdd != null)
                  PlancheHeaderAction(
                    icon: PlancheIcons.plus,
                    tooltip: addTooltip,
                    accent: true,
                    onPressed: onAdd,
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
