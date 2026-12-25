import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';

typedef FilterOption = ({String label, int? count});

/// Sélecteur de filtre à droite de la recherche : bouton de 40 px (140 px au
/// plus) puis menu déroulant avec le nombre d'articles de chaque choix.
class const StockFilterSelect({
  super.key,
  required final String label,
  required final List<FilterOption> options,
  required final int selected,
  required final ValueChanged<int> onSelected,
}) extends StatelessWidget {
  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
    final position = RelativeRect.fromLTRB(
      topLeft.dx + box.size.width - 190,
      topLeft.dy + box.size.height + 6,
      overlay.size.width - topLeft.dx - box.size.width,
      0,
    );
    final picked = await showMenu<int>(
      context: context,
      position: position,
      color: AgColors.card,
      elevation: 8,
      shadowColor: const Color(0x290B2E38),
      surfaceTintColor: Colors.transparent,
      menuPadding: const EdgeInsets.symmetric(horizontal: 14),
      constraints: const BoxConstraints(minWidth: 190, maxWidth: 280),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AgColors.control),
      ),
      items: [
        for (var i = 0; i < options.length; i++)
          PopupMenuItem<int>(
            value: i,
            height: 40,
            padding: EdgeInsets.zero,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : Border(top: BorderSide(color: AgColors.menuLine)),
              ),
              child: SizedBox(
                height: 40,
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        options[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgText.of(
                          14,
                          20,
                          weight: i == selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: i == selected
                              ? AgColors.accentDark
                              : AgColors.text,
                        ),
                      ),
                    ),
                    if (options[i].count != null)
                      Text(
                        '${options[i].count}',
                        style: AgText.of(
                          13,
                          18,
                          color: EgBrightness.pick(
                            const Color(0xFF5B7076),
                            EgTokens.darkTextSubtle,
                          ),
                        ),
                      ),
                    SizedBox(
                      width: 18,
                      child: i == selected
                          ? Icon(
                              AgIcons.check,
                              size: 16,
                              color: AgColors.accent,
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
    if (picked != null) onSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    final set = selected > 0;
    return Builder(
      builder: (context) => Semantics(
        button: true,
        label: label,
        value: options[selected].label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _open(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Container(
              height: AgLayout.control,
              padding: const EdgeInsets.only(left: 12, right: 8),
              decoration: BoxDecoration(
                color: AgColors.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: set ? AgColors.accent : AgColors.control,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Flexible(
                    child: Text(
                      options[selected].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgText.of(
                        13,
                        18,
                        weight: FontWeight.w600,
                        color: set ? AgColors.accentDark : AgColors.text,
                      ),
                    ),
                  ),
                  Icon(
                    AgIcons.chevronDown,
                    size: 13,
                    color: set
                        ? AgColors.accent
                        : EgBrightness.pick(
                            const Color(0xFF5B7076),
                            EgTokens.darkTextSubtle,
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
