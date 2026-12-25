import 'package:flutter/material.dart';

import '../../theme/brightness.dart';
import 'planche_icons.dart';
import 'planche_style.dart';

/// Message bref `.toast` : bandeau nuit (rouge si `warning`), rayon 12,
/// marges latérales de 26 px, au-dessus du pied flottant (92 px du bas).
void showPlancheToast(
  BuildContext context,
  String message, {
  bool warning = false,
  IconData? icon,
  Duration duration = const Duration(milliseconds: 2600),
}) {
  final glyph =
      icon ??
      (warning
          ? PlancheIcons.exclamationmarkCircle
          : PlancheIcons.checkmarkCircle);
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: duration,
        showCloseIcon: false,
        elevation: 8,
        closeIconColor: EgBrightness.pick(null, Colors.white),
        backgroundColor: warning
            ? PlancheColors.errorFill
            : PlancheColors.toast,
        margin: const EdgeInsets.fromLTRB(
          PlancheLayout.edge,
          0,
          PlancheLayout.edge,
          92,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Semantics(
          liveRegion: true,
          child: Row(
            spacing: 8,
            children: [
              ExcludeSemantics(
                child: Icon(glyph, size: 20, color: PlancheColors.onAccent),
              ),
              Expanded(child: Text(message, style: PlancheText.toast)),
            ],
          ),
        ),
      ),
    );
}
