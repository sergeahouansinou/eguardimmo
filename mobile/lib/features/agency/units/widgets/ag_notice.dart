import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../ui/ag_style.dart';
import 'ag_extra_icons.dart';

/// Bandeau de confirmation ou d'erreur flottant, 92 px au-dessus du bas.
void showAgNotice(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        closeIconColor: EgBrightness.pick(null, Colors.white),
        backgroundColor: error ? AgColors.errorFill : AgColors.inkFill,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(milliseconds: 2400),
        content: Semantics(
          liveRegion: true,
          child: Row(
            spacing: 8,
            children: [
              Icon(
                error ? AgExtraIcons.alert : AgExtraIcons.checkCircle,
                size: 16,
                color: AgColors.onAccent,
              ),
              Expanded(
                child: Text(
                  message,
                  style: AgText.of(
                    13,
                    18,
                    weight: FontWeight.w500,
                    color: AgColors.onAccent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
}
