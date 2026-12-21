import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../models/lease_action_args.dart';
import '../../models/lease_detail.dart';
import 'lease_rent_tab.dart';

class const LeaseUnitsTab({
  super.key,
  required final Lease lease,
  required final DateTime today,
  required final bool canWrite,
  required final LeaseActionOpener onAction,
  required final void Function(LeaseUnitLine line) onEnd,
  required final void Function(LeaseUnitLine line) onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final editable = canWrite && lease.canEditLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Lots du bail'),
        if (lease.units.isEmpty)
          Text(
            'Aucun lot n’est rattaché à ce bail.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          RuledGroup(
            children: [
              for (final line in lease.units)
                Opacity(
                  opacity: line.isClosed(today) ? 0.5 : 1,
                  child: RegisterRow(
                    title: line.unit.label,
                    subtitle: line.endDate == null
                        ? 'Depuis le ${Formatters.dateLong(line.validFrom)}'
                        : 'Du ${Formatters.dateLong(line.validFrom)} au ${Formatters.dateLong(line.endDate!)}',
                    status: StatusPill(
                      label: line.isClosed(today)
                          ? 'Terminé'
                          : line.isMain
                          ? 'Lot principal'
                          : 'Lot annexe',
                      tone: line.isMain && !line.isClosed(today)
                          ? PillTone.info
                          : PillTone.neutral,
                    ),
                    onTap: () => onOpen(line),
                  ),
                ),
            ],
          ),
        if (editable) ...[
          const SizedBox(height: AppSpacing.md),
          for (final line in lease.units.where((l) => l.isOpen))
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => onEnd(line),
                child: Text(
                  line.isMain
                      ? 'Remplacer le lot principal : ${line.unit.label}'
                      : 'Retirer : ${line.unit.label}',
                ),
              ),
            ),
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              TextButton(
                onPressed: () => onAction(LeaseActionKind.addUnit),
                child: const Text('Ajouter un lot'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
