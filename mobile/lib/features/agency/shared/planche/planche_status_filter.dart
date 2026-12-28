import 'package:flutter/material.dart';

import 'planche_icons.dart';
import 'planche_style.dart';

class const PlancheFilterOption<T>({
  required final T value,
  required final String label,
  final int? count,
}) {}

/// Select de statut du gros titre (`.stf` et son menu `.stf-m`) : bouton de
/// 36 px, menu blanc de rayon 14 avec les effectifs et une coche.
/// [isSet] vrai (un filtre est posé) teinte le bouton en bleu.
class const PlancheStatusFilter<T>({
  super.key,
  required final List<PlancheFilterOption<T>> options,
  required final T selected,
  required final ValueChanged<T> onSelected,
  final String semanticLabel = 'Filtrer par statut',
  final bool isSet = false,
  final bool compact = false,
}) extends StatelessWidget {
  PlancheFilterOption<T> get _current => options.firstWhere(
    (option) => option.value == selected,
    orElse: () => options.first,
  );

  @override
  Widget build(BuildContext context) {
    final color = isSet ? PlancheColors.accentDark : PlancheColors.text;
    return Semantics(
      container: true,
      label: semanticLabel,
      value: _current.label,
      // Une valeur null fermerait le menu comme un abandon : le record l'évite.
      child: PopupMenuButton<({T value})>(
        tooltip: semanticLabel,
        initialValue: (value: selected),
        onSelected: (picked) => onSelected(picked.value),
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        color: PlancheColors.card,
        surfaceTintColor: Colors.transparent,
        shadowColor: const Color(0x290B2E38),
        elevation: 8,
        menuPadding: const EdgeInsets.symmetric(horizontal: 14),
        constraints: const BoxConstraints(minWidth: 190, maxWidth: 280),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlancheLayout.radius),
          side: BorderSide(color: PlancheColors.border),
        ),
        itemBuilder: (context) => [
          for (var i = 0; i < options.length; i++)
            PopupMenuItem<({T value})>(
              value: (value: options[i].value),
              height: 44,
              padding: EdgeInsets.zero,
              child: _MenuRow(
                option: options[i],
                selected: options[i].value == selected,
                first: i == 0,
              ),
            ),
        ],
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: compact ? 140 : 168,
            minHeight: compact ? 40 : 36,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: PlancheColors.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSet ? PlancheColors.accent : PlancheColors.border,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Flexible(
                    child: Text(
                      _current.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        height: 18 / 13,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                  Icon(
                    PlancheIcons.chevronDown,
                    size: 13,
                    color: isSet ? PlancheColors.accent : PlancheColors.subtle,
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

class const _MenuRow<T>({
  required final PlancheFilterOption<T> option,
  required final bool selected,
  required final bool first,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      decoration: BoxDecoration(
        border: first
            ? null
            : Border(top: BorderSide(color: PlancheColors.menuLine)),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              option.label,
              style: TextStyle(
                fontSize: 14,
                height: 20 / 14,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? PlancheColors.accentDark : PlancheColors.text,
              ),
            ),
          ),
          if (option.count != null)
            Text(
              '${option.count}',
              style: TextStyle(fontSize: 13, color: PlancheColors.subtle),
            ),
          SizedBox(
            width: 18,
            child: Opacity(
              opacity: selected ? 1 : 0,
              child: Icon(
                PlancheIcons.check,
                size: 16,
                color: PlancheColors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
