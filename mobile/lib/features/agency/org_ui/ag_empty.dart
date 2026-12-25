import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'ag_style.dart';

/// Liste vide : cercle teinté, titre, phrase d'aide, sans cadre.
class const AgEmpty({
  super.key,
  required final String title,
  final String? message,
  final IconData icon = AgIcons.emptyBox,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        spacing: 6,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: EgBrightness.pick(
                const Color(0xFFF1F9FB),
                EgTokens.darkActionSubtle,
              ),
            ),
            child: Icon(icon, size: 32, color: AgC.accent),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 20 / 15,
              fontWeight: FontWeight.w600,
              color: AgC.text,
            ),
          ),
          if (message case final message?)
            Text(message, textAlign: TextAlign.center, style: AgText.caption),
        ],
      ),
    );
  }
}
