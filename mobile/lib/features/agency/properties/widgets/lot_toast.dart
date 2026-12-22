import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';
import 'lot_icons.dart';

/// Message flottant de la maquette : 104 px au-dessus du bas, rouge en erreur.
void showLotToast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? AgColors.error : AgColors.text,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 104),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(milliseconds: 2400),
        content: Semantics(
          liveRegion: true,
          child: Row(
            spacing: 8,
            children: [
              const Icon(LotIcons.done, size: 16, color: AgColors.white),
              Expanded(
                child: Text(
                  message,
                  style: AgText.of(
                    13,
                    18,
                    weight: FontWeight.w500,
                    color: AgColors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
}
