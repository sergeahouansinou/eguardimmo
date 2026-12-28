import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'ag_icons.dart';
import 'ag_style.dart';

/// Champ de recherche de 40 px : loupe, saisie, fond blanc, filet de contrôle.
class const AgSearchField({
  super.key,
  required final String hint,
  required final String semanticLabel,
  required final ValueChanged<String> onChanged,
  final TextEditingController? controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: AgLayout.control,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: AgColors.card,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AgColors.control),
    ),
    child: Row(
      spacing: 8,
      children: [
        Icon(AgIcons.search, size: 18, color: AgColors.muted),
        Expanded(
          child: Semantics(
            label: semanticLabel,
            textField: true,
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: AgText.of(14, 20),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                filled: false,
                hintText: hint,
                hintStyle: AgText.of(14, 20, color: AgColors.muted),
                contentPadding: const EdgeInsets.symmetric(horizontal: 2),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Bouton carré de 40 px à filet (filtres à côté d'une recherche).
class const AgSquareButton({
  super.key,
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback? onPressed,
  final bool active = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: Material(
        color: AgColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: AgColors.control),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: AgLayout.control,
            child: Icon(
              icon,
              size: 20,
              color: active ? AgColors.accent : AgColors.text2,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Rangée de puces à défilement horizontal débordant sur les bords de l'écran.
class const AgChipRow<T>({
  super.key,
  required final String label,
  required final List<(T, String)> options,
  required final T selected,
  required final ValueChanged<T> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    child: SizedBox(
      height: 30,
      child: OverflowBox(
        maxWidth: MediaQuery.sizeOf(context).width,
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            itemCount: options.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) => AgChip(
              label: options[i].$2,
              selected: options[i].$1 == selected,
              onTap: () => onSelected(options[i].$1),
            ),
          ),
        ),
      ),
    ),
  );
}

class const AgChip({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
  final IconData? icon,
  final Color? tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ink = tone ?? (selected ? AgColors.accentDark : AgColors.text2);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          heightFactor: 1,
          child: Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: selected ? AgColors.chipSelected : AgColors.card,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: selected
                    ? (tone ?? AgColors.accentFill)
                    : AgColors.control,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 5,
              children: [
                if (icon != null) Icon(icon, size: 16, color: ink),
                Text(
                  label,
                  style: AgText.of(
                    13,
                    20,
                    weight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: ink,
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

/// Commutateur segmenté : fond gris, segment actif blanc à filet.
class const AgSegments<T>({
  super.key,
  required final String label,
  required final List<(T, String)> options,
  required final T? selected,
  required final ValueChanged<T> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    child: Container(
      height: 36,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AgColors.segment,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        spacing: 2,
        children: [
          for (final (value, text) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                label: text,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(value),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: value == selected
                        ? BoxDecoration(
                            color: AgColors.card,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AgColors.control),
                          )
                        : null,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        text,
                        maxLines: 1,
                        style: AgText.of(
                          13,
                          20,
                          weight: value == selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: value == selected
                              ? AgColors.text
                              : AgColors.text2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Sélecteur de statut à droite du titre : bouton 36 px puis menu déroulant.
class const AgStatusSelect({
  super.key,
  required final String label,
  required final List<String> options,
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
      constraints: const BoxConstraints.tightFor(width: 190),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AgColors.control),
      ),
      items: [
        for (var i = 0; i < options.length; i++)
          PopupMenuItem<int>(
            value: i,
            height: 44,
            padding: EdgeInsets.zero,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : Border(top: BorderSide(color: AgColors.menuLine)),
              ),
              child: SizedBox(
                height: 44,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        options[i],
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
                    if (i == selected)
                      Icon(AgIcons.check, size: 16, color: AgColors.accent),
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
  Widget build(BuildContext context) => Builder(
    builder: (context) => Semantics(
      button: true,
      label: label,
      value: options[selected],
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _open(context),
        child: Container(
          height: 36,
          padding: const EdgeInsets.only(left: 12, right: 8),
          decoration: BoxDecoration(
            color: AgColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AgColors.control),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Text(
                options[selected],
                style: AgText.of(13, 18, weight: FontWeight.w600),
              ),
              Icon(
                AgIcons.chevronDown,
                size: 13,
                color: EgBrightness.pick(
                  const Color(0xFF5B7076),
                  EgTokens.darkTextSubtle,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
