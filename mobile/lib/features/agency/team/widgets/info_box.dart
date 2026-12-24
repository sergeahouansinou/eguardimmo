import 'package:flutter/material.dart';

import '../../org_ui/ag_style.dart';

/// Encart d'information teinté (`.info`).
class const InfoBox({super.key, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0x141A6F84),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const Icon(AgIcons.info, size: 16, color: AgC.accentDark),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                height: 16 / 12,
                color: AgC.accentDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
