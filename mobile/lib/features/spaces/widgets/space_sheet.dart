import 'package:flutter/material.dart';

import '../../sebook/widgets/home/home_sheet.dart';
import 'space_style.dart';

/// Feuille d'actions des maquettes : titre, lignes d'options de 48 px, option
/// « Fermer » en pied.
Future<void> showSpSheet(
  BuildContext context, {
  required String title,
  required List<Widget> options,
  Widget? lead,
}) => showHomeSheet<void>(
  context,
  builder: (sheet) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(10, 22, 10, 6),
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 15,
              height: 20 / 15,
              fontWeight: FontWeight.w600,
              color: HomeColors.text,
            ),
          ),
        ),
      ),
      Flexible(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [?lead, ...options],
          ),
        ),
      ),
      SpSheetOption(
        icon: SpIcons.close,
        label: 'Fermer',
        muted: true,
        onTap: () => Navigator.of(sheet).pop(),
      ),
      const SizedBox(height: 8),
    ],
  ),
);

/// Choix unique dans une liste : la feuille se referme sur la sélection.
Future<void> pickSpOption<T>(
  BuildContext context, {
  required String title,
  required List<(T, String)> options,
  required T? selected,
  required ValueChanged<T> onSelected,
}) => showSpSheet(
  context,
  title: title,
  options: [
    for (final (value, label) in options)
      Builder(
        builder: (sheet) => Semantics(
          button: true,
          selected: value == selected,
          child: SpSheetOption(
            icon: value == selected ? SpIcons.check : null,
            label: label,
            accent: value == selected,
            onTap: () {
              Navigator.of(sheet).pop();
              onSelected(value);
            },
          ),
        ),
      ),
  ],
);

class const SpSheetOption({
  super.key,
  required final IconData? icon,
  required final String label,
  required final VoidCallback onTap,
  final bool muted = false,
  final bool accent = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = muted
        ? HomeColors.text2
        : accent
        ? HomeColors.accentDark
        : HomeColors.text;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            spacing: 12,
            children: [
              SizedBox(
                width: 20,
                child: icon == null ? null : Icon(icon, size: 20, color: color),
              ),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: accent ? FontWeight.w600 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
