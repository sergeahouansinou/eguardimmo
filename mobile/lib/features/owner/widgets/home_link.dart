import 'package:flutter/material.dart';

import '../../spaces/widgets/space_style.dart';

/// Lien de tête de section : texte accent foncé de 13 px et chevron.
class const HomeLink({
  super.key,
  required final String label,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32, minWidth: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  height: 20 / 13,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.accentDark,
                ),
              ),
              const Icon(
                SpIcons.chevron,
                size: 14,
                color: HomeColors.accentDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
