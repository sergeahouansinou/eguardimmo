import 'package:flutter/material.dart';

import '../../../org_ui/ag_style.dart';

/// Encadré rouge discret (`.wn`) : avertissement ou échec à lire avant d'agir.
class const AgWarnNote({
  super.key,
  required final String message,
  final IconData icon = AgIcons.warning,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0x14F6465D),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Icon(icon, size: 18, color: AgC.error),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 12,
                  height: 17 / 12,
                  color: AgC.error,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
