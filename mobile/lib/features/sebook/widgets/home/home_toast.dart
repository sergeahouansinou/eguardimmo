import 'package:flutter/material.dart';

import 'home_style.dart';

/// Message bref de la maquette : bandeau nuit en bas d'écran, rouge pour un
/// avertissement.
void showHomeToast(
  BuildContext context,
  String message, {
  bool warning = false,
  Duration duration = const Duration(milliseconds: 1800),
}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: duration,
        backgroundColor: warning ? HomeColors.error : HomeColors.text,
        elevation: 8,
        margin: const EdgeInsets.fromLTRB(26, 0, 26, 92),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          spacing: 8,
          children: [
            Icon(
              warning ? HomeIcons.report : HomeIcons.toastCheck,
              size: 20,
              color: HomeColors.white,
            ),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w500,
                  color: HomeColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}
