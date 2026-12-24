import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_rows.dart';
import '../../../kit/kit_style.dart';
import '../../models/tenant_summary.dart';

KitTone toneOf(TenantStanding standing) => switch (standing) {
  TenantStanding.overdue => KitTone.danger,
  TenantStanding.upToDate => KitTone.ok,
  TenantStanding.noLease => KitTone.neutral,
};

class const TenantListRow({
  super.key,
  required final TenantSummary tenant,
  required final bool expanded,
  required final String currency,
  required final bool reminded,
  required final bool busy,
  required final VoidCallback onToggle,
  required final VoidCallback onOpen,
  required final VoidCallback onReceipts,
  required final VoidCallback? onRemind,
  required final VoidCallback? onCreateLease,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final standing = tenant.standing;
    return KitExpandRow(
      title: tenant.name,
      subtitle: tenant.subtitle,
      expanded: expanded,
      onToggle: onToggle,
      tone: toneOf(standing),
      status: standing.label,
      trailing: switch (standing) {
        TenantStanding.noLease => '—',
        TenantStanding.overdue => tenant.debt!.text,
        TenantStanding.upToDate => Formatters.money(0, currency: currency),
      },
      actions: [
        KitRowAction(label: 'Fiche', onPressed: onOpen),
        KitRowAction(label: 'Quittances', onPressed: onReceipts),
        if (standing == TenantStanding.overdue && onRemind != null)
          if (reminded)
            const _Sent()
          else
            KitRowAction(label: 'Relancer', onPressed: busy ? null : onRemind),
        if (standing == TenantStanding.noLease && onCreateLease != null)
          KitRowAction(label: 'Créer un bail', onPressed: onCreateLease),
      ],
    );
  }
}

class const _Sent() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 32,
    child: Center(
      child: Text(
        'Relance envoyée',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: KitColors.okDark,
        ),
      ),
    ),
  );
}
