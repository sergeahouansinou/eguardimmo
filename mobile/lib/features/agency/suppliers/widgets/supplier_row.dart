import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/supplier_profile.dart';
import 'supplier_trade_icon.dart';

PlancheTone supplierStatusTone(SupplierStatus status) => switch (status) {
  SupplierStatus.active => PlancheTone.ok,
  SupplierStatus.suspended => PlancheTone.warning,
  SupplierStatus.archived => PlancheTone.neutral,
};

PlancheBadge supplierStatusBadge(SupplierStatus status) =>
    PlancheBadge(label: status.label, tone: supplierStatusTone(status));

String contractsCountLabel(int count) => switch (count) {
  0 => 'Aucun contrat',
  1 => '1 contrat',
  _ => '$count contrats',
};

/// Ligne de la liste des fournisseurs (`.rc`) : pastille du métier, nom et
/// statut, métiers, type et téléphone, puis préférence, contrats et paiement.
class const SupplierRow(
  final SupplierProfile supplier, {
  super.key,
  required final String trades,
  final String? firstTrade,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final contact = supplier.contact;
    return PlancheRegisterCard(
      onTap: onTap,
      semanticLabel: supplier.name,
      gap: 4,
      children: [
        Row(
          spacing: 10,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SupplierTile(trade: firstTrade),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 2,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          supplier.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PlancheText.t1,
                        ),
                      ),
                      Flexible(child: supplierStatusBadge(supplier.status)),
                    ],
                  ),
                  if (trades.isNotEmpty)
                    Text(
                      trades,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t2,
                    ),
                ],
              ),
            ),
          ],
        ),
        if (contact != null)
          Wrap(
            spacing: 12,
            runSpacing: 2,
            children: [
              PlancheMeta(text: contact.headline, icon: PlancheIcons.person),
              if (contact.phone != null)
                PlancheMeta(text: contact.phone!, icon: PlancheIcons.phone),
            ],
          ),
        PlancheBadgeRow(
          badges: [
            if (supplier.preferred)
              const PlancheBadge(
                label: 'Préféré',
                tone: PlancheTone.warning,
                icon: PlancheIcons.starFill,
              ),
            PlancheBadge(label: contractsCountLabel(supplier.contractsCount)),
            if (supplier.paymentTermsDays != null)
              PlancheBadge(
                label: supplier.paymentLabel,
                tone: PlancheTone.info,
              ),
          ],
        ),
      ],
    );
  }
}
