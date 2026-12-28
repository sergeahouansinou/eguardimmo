import 'package:flutter/material.dart';

import 'home_style.dart';

/// Champ de sélection compact : le choix courant et un chevron, le menu
/// s'ouvre au toucher. Les options sont désignées par leur rang.
class const HomeSelect({
  super.key,
  required final String label,
  required final List<String> options,
  required final int selected,
  required final ValueChanged<int> onSelected,
  final String? placeholder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      value: selected < 0 ? placeholder : options[selected],
      child: PopupMenuButton<int>(
        tooltip: label,
        initialValue: selected < 0 ? null : selected,
        onSelected: onSelected,
        position: PopupMenuPosition.under,
        color: HomeColors.card,
        itemBuilder: (context) => [
          for (var i = 0; i < options.length; i++)
            PopupMenuItem<int>(
              value: i,
              child: Text(
                options[i],
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: i == selected ? FontWeight.w600 : FontWeight.w400,
                  color: i == selected
                      ? HomeColors.accentDark
                      : HomeColors.text,
                ),
              ),
            ),
        ],
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 112),
          child: Container(
            height: 32,
            padding: const EdgeInsets.only(left: 12, right: 8),
            decoration: BoxDecoration(
              color: HomeColors.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: HomeColors.control),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 6,
              children: [
                Flexible(
                  child: Text(
                    selected < 0 ? placeholder ?? '' : options[selected],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 20 / 13,
                      fontWeight: FontWeight.w500,
                      color: selected < 0 ? HomeColors.muted : HomeColors.text,
                    ),
                  ),
                ),
                Icon(HomeIcons.chevronDown, size: 16, color: HomeColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
