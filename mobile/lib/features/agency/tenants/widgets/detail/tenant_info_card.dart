import 'package:flutter/material.dart';

import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';

/// Carte d'information de l'onglet Infos (.card) : titre à icône, lignes
/// libellé-valeur séparées d'un filet, action facultative à droite du titre.
class const TenantInfoCard({
  super.key,
  required final IconData icon,
  required final String title,
  final List<(String, String)> rows = const [],
  final List<Widget> children = const [],
  final Widget? action,
  final String? empty,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return KitCard(
      framed: true,
      gap: 6,
      children: [
        Row(
          spacing: 8,
          children: [
            Icon(icon, size: 20, color: KitColors.okDark),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w700,
                  color: KitColors.text,
                ),
              ),
            ),
            if (action != null) Flexible(child: action!),
          ],
        ),
        if (rows.isEmpty && children.isEmpty && empty != null)
          Text(empty!, style: KitText.sub),
        if (rows.isNotEmpty) KitFacts(rows: rows),
        ...children,
      ],
    );
  }
}
