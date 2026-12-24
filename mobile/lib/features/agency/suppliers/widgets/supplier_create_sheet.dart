import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

enum SupplierCreation() {
  supplier,
  contract,
}

/// Feuille « Créer » du « + » : nouveau fournisseur ou nouveau contrat.
Future<SupplierCreation?> showSupplierCreateSheet(BuildContext context) =>
    showPlancheSheet<SupplierCreation>(
      context,
      maxHeightFactor: .5,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PlancheSheetTitle('Créer'),
            PlancheSheetOption(
              label: 'Nouveau fournisseur',
              icon: PlancheIcons.building,
              iconColor: PlancheColors.accent,
              onTap: () => Navigator.of(sheet).pop(SupplierCreation.supplier),
            ),
            PlancheSheetOption(
              label: 'Nouveau contrat',
              icon: PlancheIcons.document,
              onTap: () => Navigator.of(sheet).pop(SupplierCreation.contract),
            ),
            PlancheSheetOption(
              label: 'Fermer',
              muted: true,
              onTap: () => Navigator.of(sheet).pop(),
            ),
          ],
        ),
      ),
    );
