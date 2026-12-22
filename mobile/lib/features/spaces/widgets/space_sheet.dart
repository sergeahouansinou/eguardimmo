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
  builder: (sheet) => SingleChildScrollView(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 6),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                height: 20 / 15,
                fontWeight: FontWeight.w600,
                color: HomeColors.text,
              ),
            ),
          ),
        ),
        ?lead,
        ...options,
        SpSheetOption(
          icon: SpIcons.close,
          label: 'Fermer',
          muted: true,
          onTap: () => Navigator.of(sheet).pop(),
        ),
        const SizedBox(height: 8),
      ],
    ),
  ),
);

class const SpSheetOption({
  super.key,
  required final IconData icon,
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
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            spacing: 12,
            children: [
              Icon(icon, size: 20, color: color),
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
