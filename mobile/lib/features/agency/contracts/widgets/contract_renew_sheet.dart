import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/contract_formats.dart';
import '../models/supplier_contract.dart';

/// Choix du contrat à renouveler (actif ou expiré).
Future<SupplierContract?> showContractRenewSheet(
  BuildContext context,
  List<SupplierContract> contracts,
) => showPlancheSheet<SupplierContract>(
  context,
  maxHeightFactor: .7,
  pinnedHeader: true,
  builder: (sheet) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PlancheSheetTitle('Renouveler un contrat'),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              children: [
                if (contracts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: PlancheNote(
                      text: 'Aucun contrat actif ou expiré à renouveler.',
                    ),
                  ),
                for (final contract in contracts)
                  PlancheSheetOption(
                    label: contract.title,
                    sub:
                        '${contract.reference} · ${contract.supplier.label} · ${contractPeriod(contract)}',
                    icon: PlancheIcons.document,
                    onTap: () => Navigator.of(sheet).pop(contract),
                  ),
                PlancheSheetOption(
                  label: 'Fermer',
                  muted: true,
                  onTap: () => Navigator.of(sheet).pop(),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  ),
);
