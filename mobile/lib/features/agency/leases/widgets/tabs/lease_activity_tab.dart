import 'package:flutter/material.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../kit/kit_sections.dart';
import '../../../money/money_route_names.dart';
import '../../../money/rent/rent_route_names.dart';
import '../detail/lease_detail_atoms.dart';
import '../detail/lease_detail_context.dart';

/// Onglet Activités : accès aux quittances, paiements, dépenses et états des lieux.
List<Widget> leaseActivityTab(LeaseDetailContext c) {
  final lease = ResourceArgs(c.lease.id);
  return [
    const LeaseSectionTitle('Quittances'),
    KitRegister(
      children: [
        LeaseLinkRow(
          icon: LeaseIcons.receipts,
          label: 'Appels de loyer & quittances',
          onTap: () => c.open(MoneyRoutes.receipts),
        ),
        LeaseLinkRow(
          icon: LeaseIcons.add,
          label: 'Appel de loyer',
          onTap: () => c.open(RentRoutes.lease, arguments: lease),
        ),
      ],
    ),
    const LeaseSectionTitle('Paiements & dépenses'),
    KitRegister(
      children: [
        LeaseLinkRow(
          icon: LeaseIcons.payments,
          label: 'Paiements',
          onTap: () => c.open(MoneyRoutes.payments),
        ),
        LeaseLinkRow(
          icon: LeaseIcons.expenses,
          label: 'Dépenses',
          onTap: () => c.open(MoneyRoutes.expenses),
        ),
      ],
    ),
    const LeaseSectionTitle('États des lieux'),
    KitRegister(
      children: [
        LeaseLinkRow(
          icon: LeaseIcons.inspections,
          label: 'Voir les états des lieux',
          onTap: () => c.open(RouteName.agencyInspections, arguments: lease),
        ),
        LeaseLinkRow(
          icon: LeaseIcons.add,
          label: 'Nouvel état des lieux',
          onTap: () => c.open(RouteName.agencyInspectionNew, arguments: lease),
        ),
      ],
    ),
  ];
}
