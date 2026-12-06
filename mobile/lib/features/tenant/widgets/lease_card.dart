import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/register_row.dart';
import '../../../core/widgets/status_pill.dart';
import '../models/tenant_lease.dart';

PillTone leasePhaseTone(LeasePhase phase) => switch (phase) {
  LeasePhase.upcoming => PillTone.info,
  LeasePhase.running => PillTone.success,
  LeasePhase.notice => PillTone.warning,
  LeasePhase.ended => PillTone.neutral,
};

String leaseTitle(TenantLease lease) => switch (lease.mainUnit) {
  final unit? => '${unit.typeLabel} · ${unit.propertyName}',
  null => 'Bail ${lease.reference}',
};

class const LeaseCard({
  super.key,
  required final TenantLease lease,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final end = lease.endDate;
    final period = end == null
        ? 'Depuis le ${Formatters.dateLong(lease.startsOn)}'
        : Formatters.dateRange(lease.startsOn, end);
    return RegisterRow(
      icon: Icons.home_work_outlined,
      iconTone: leasePhaseTone(lease.phase),
      title: leaseTitle(lease),
      subtitle: [
        if (lease.mainUnit case final unit?)
          '${unit.address.oneLine}\n${unit.details}',
        '$period · ${lease.agencyName}',
      ].join('\n'),
      status: StatusPill(
        label: lease.phase.label,
        tone: leasePhaseTone(lease.phase),
      ),
      note: lease.reference,
      onTap: onTap,
      semanticLabel: '${leaseTitle(lease)}, ${lease.phase.label}',
    );
  }
}
