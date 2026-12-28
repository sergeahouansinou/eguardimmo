import 'package:flutter/material.dart';

import 'ag_style.dart';

/// Champ de recherche des planches (`.srch`) : cadre blanc, loupe à gauche.
class const AgSearchField({
  super.key,
  required final TextEditingController controller,
  required final String placeholder,
  required final ValueChanged<String> onChanged,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AgC.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AgC.box),
      ),
      child: Row(
        spacing: 8,
        children: [
          Icon(AgIcons.search, size: 18, color: AgC.muted),
          Expanded(
            child: Semantics(
              label: semanticLabel ?? placeholder,
              textField: true,
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: AgText.input,
                cursorColor: AgC.accent,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  filled: false,
                  hintText: placeholder,
                  hintStyle: TextStyle(fontSize: 15, color: AgC.muted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Select de statut à droite d'un titre (`.stf`) : bouton 36 px, menu avec
/// effectifs et coche ; l'option 0 est « tous ».
class const AgStatusSelect({
  super.key,
  required final List<String> labels,
  required final int selected,
  required final ValueChanged<int> onSelected,
  required final String semanticLabel,
  final List<int?> counts = const [],
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final set = selected > 0;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 168),
      child: Semantics(
        container: true,
        label: semanticLabel,
        value: labels[selected],
        child: PopupMenuButton<int>(
          tooltip: semanticLabel,
          initialValue: selected,
          onSelected: onSelected,
          position: PopupMenuPosition.under,
          offset: const Offset(0, 6),
          color: AgC.card,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AgC.box),
          ),
          constraints: const BoxConstraints(minWidth: 190, maxWidth: 280),
          itemBuilder: (context) => [
            for (var i = 0; i < labels.length; i++)
              PopupMenuItem<int>(
                value: i,
                height: 44,
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        labels[i],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: i == selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: i == selected ? AgC.accentDark : AgC.text,
                        ),
                      ),
                    ),
                    if (i < counts.length && counts[i] != null)
                      Text(
                        '${counts[i]}',
                        style: TextStyle(fontSize: 13, color: AgC.muted),
                      ),
                    Icon(
                      AgIcons.check,
                      size: 16,
                      color: i == selected ? AgC.accent : Colors.transparent,
                    ),
                  ],
                ),
              ),
          ],
          child: Container(
            height: 36,
            padding: const EdgeInsets.only(left: 12, right: 8),
            decoration: BoxDecoration(
              color: AgC.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: set ? AgC.accent : AgC.box),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Flexible(
                  child: Text(
                    labels[selected],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: set ? AgC.accentDark : AgC.text,
                    ),
                  ),
                ),
                Icon(
                  AgIcons.chevronDown,
                  size: 13,
                  color: set ? AgC.accent : AgC.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
