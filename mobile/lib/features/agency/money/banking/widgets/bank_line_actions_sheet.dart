import 'package:flutter/material.dart';

import '../../../org_ui/ag_overlays.dart';
import '../../../org_ui/ag_reg.dart';
import '../models/bank_enums.dart';

/// Choix de la feuille « Autres actions » : frais bancaires ou ignorer
/// avec un motif.
class const LineActionChoice({final IgnoreReason? ignore}) {
  bool get bankCharges => ignore == null;
}

Future<LineActionChoice?> showLineActionsSheet(BuildContext context) =>
    showAgSheet<LineActionChoice>(
      context,
      builder: (context) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AgSheetTitle(title: 'Autres actions'),
            AgSheetOption(
              label: 'Comptabiliser en frais bancaires',
              icon: const IconData(0xf8ed, fontFamily: 'AuthIcons'),
              onTap: () => Navigator.of(context).pop(const LineActionChoice()),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: AgSection(title: 'Ignorer ce mouvement'),
            ),
            for (final reason in IgnoreReason.values)
              AgSheetOption(
                label: reason.label,
                icon: const IconData(0xf404, fontFamily: 'AuthIcons'),
                onTap: () =>
                    Navigator.of(context).pop(LineActionChoice(ignore: reason)),
              ),
            AgSheetOption(
              label: 'Fermer',
              icon: const IconData(0xf3cf, fontFamily: 'AuthIcons'),
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
