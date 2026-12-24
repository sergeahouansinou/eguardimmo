import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/contract_formats.dart';
import '../models/supplier_contract.dart';
import 'contract_badges.dart';

/// Ligne de la liste des contrats (`.rc.ct`) : titre et statut, fournisseur et
/// fréquence, montant, période et bien.
class const ContractCard(
  final SupplierContract contract, {
  super.key,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheRegisterCard(
      onTap: onTap,
      semanticLabel: contract.title,
      gap: 5,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                contract.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PlancheText.t1,
              ),
            ),
            Flexible(child: contractStatusBadge(contract.status)),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: PlancheMeta(
                text: contract.supplier.label,
                icon: PlancheIcons.building,
              ),
            ),
            Flexible(child: contractFrequencyBadge(contract.frequency)),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            Flexible(
              child: Text(
                contract.amount.text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PlancheText.amount.copyWith(fontSize: 15),
              ),
            ),
            if (contract.autoRenew) Flexible(child: contractAutoBadge()),
          ],
        ),
        Wrap(
          spacing: 12,
          runSpacing: 2,
          children: [
            PlancheMeta(
              text: contractPeriod(contract),
              icon: PlancheIcons.calendar,
            ),
            PlancheMeta(text: contract.propertyLabel, icon: PlancheIcons.home),
          ],
        ),
      ],
    );
  }
}
