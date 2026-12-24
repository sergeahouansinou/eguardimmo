import 'package:flutter/material.dart';

import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/tenancy.dart';
import '../../models/tenant_lease_facts.dart';
import '../tenant_atoms.dart';
import '../tenant_icons.dart';
import 'tenant_header.dart';

class const TenantLeasesTab({
  super.key,
  required final List<TenantLease> leases,
  required final void Function(TenantLease lease) onOpen,
  required final void Function(TenantLease lease)? onOpeningBalance,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (leases.isEmpty) {
      return const KitEmpty(
        title: 'Aucun bail',
        message: 'Ce locataire n’est rattaché à aucun bail.',
        icon: TenantIcons.lease,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final lease in leases)
          _LeaseCard(
            lease: lease,
            onOpen: () => onOpen(lease),
            onOpeningBalance:
                onOpeningBalance != null &&
                    lease.line.isLive &&
                    lease.line.role == LeaseRole.tenant
                ? () => onOpeningBalance!(lease)
                : null,
          ),
      ],
    );
  }
}

class const _LeaseCard({
  required final TenantLease lease,
  required final VoidCallback onOpen,
  required final VoidCallback? onOpeningBalance,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final facts = TenantLeaseFacts(lease);
    final line = lease.line;
    final live = line.isLive;
    final role = line.role == LeaseRole.tenant ? null : line.role.label;
    return KitCard(
      framed: true,
      gap: 8,
      children: [
        Semantics(
          button: true,
          label: 'Bail ${facts.title}',
          excludeSemantics: true,
          child: InkWell(
            onTap: onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            facts.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 18 / 13,
                              fontWeight: FontWeight.w600,
                              color: KitColors.text,
                            ),
                          ),
                          Text(
                            ['Bail ${line.reference}', ?role].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KitText.label.copyWith(
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TenantPill(
                      label: live ? 'En cours' : 'Terminé',
                      tone: live ? TenantPillTone.ok : TenantPillTone.neutral,
                    ),
                  ],
                ),
                _Line(
                  icon: TenantIcons.calendar,
                  text: '${tenantDate(facts.start)} → ${tenantDate(facts.end)}',
                ),
                if (facts.priceLine.isNotEmpty)
                  _Line(icon: TenantIcons.lease, text: facts.priceLine),
              ],
            ),
          ),
        ),
        if (onOpeningBalance != null)
          KitButton(
            label: 'Initialiser le solde d’ouverture',
            icon: TenantIcons.balance,
            expanded: true,
            onPressed: onOpeningBalance,
          ),
      ],
    );
  }
}

class const _Line({required final IconData icon, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 6,
    children: [
      Icon(icon, size: 14, color: KitColors.muted),
      Expanded(
        child: Text(
          text,
          style: KitText.label.copyWith(fontWeight: FontWeight.w400),
        ),
      ),
    ],
  );
}
