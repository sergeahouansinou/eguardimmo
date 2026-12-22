import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Bouton `.ct` : icône de 24 px au-dessus d'un libellé de 12 px.
class const ContactAction({
  super.key,
  required final IconData icon,
  required final Color color,
  required final String label,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheTappable(
      onTap: onTap,
      semanticLabel: label,
      minWidth: 0,
      fill: true,
      focusRadius: 10,
      builder: (context, pressed) => Opacity(
        opacity: pressed ? .6 : 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
          child: Column(
            spacing: 6,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 24, color: color)),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w600,
                  color: PlancheColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
