import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../models/lease_action_args.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';
import 'lease_rent_tab.dart';

String partyPeriod(LeasePartyLine line) => line.endDate == null
    ? 'Depuis le ${Formatters.dateLong(line.validFrom)}'
    : 'Du ${Formatters.dateLong(line.validFrom)} au ${Formatters.dateLong(line.endDate!)}';

class const LeasePartiesTab({
  super.key,
  required final Lease lease,
  required final DateTime today,
  required final bool canWrite,
  required final LeaseActionOpener onAction,
  required final void Function(LeasePartyLine line) onEnd,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final editable = canWrite && lease.canEditLight;
    final names = {
      for (final line in lease.parties) line.party.id: line.party.label,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final role in PartyRole.values)
          if (lease.parties.any((line) => line.role == role)) ...[
            SectionLabel(title: role.plural),
            RuledGroup(
              children: [
                for (final line in lease.parties.where((l) => l.role == role))
                  Opacity(
                    opacity: line.isClosed(today) ? 0.5 : 1,
                    child: RegisterRow(
                      title: line.party.label,
                      subtitle: [
                        partyPeriod(line),
                        if (line.jointLiability) 'Solidaire',
                        if (line.guaranteesPartyId case final id?)
                          'Garantit ${names[id] ?? 'un locataire'}',
                        if (line.guarantee case final guarantee?)
                          'Plafond ${guarantee.limit.text}'
                              '${guarantee.endsOn == null ? '' : ' jusqu’au ${Formatters.dateLong(guarantee.endsOn!)}'}',
                      ].join(' · '),
                      status: line.isClosed(today)
                          ? const StatusPill(label: 'Terminé')
                          : null,
                    ),
                  ),
              ],
            ),
            if (editable)
              for (final line in lease.parties.where(
                (l) => l.role == role && l.isOpen,
              ))
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => onEnd(line),
                    child: Text('Mettre fin : ${line.party.label}'),
                  ),
                ),
            const SizedBox(height: AppSpacing.section),
          ],
        if (lease.parties.isEmpty)
          Text(
            'Aucune partie n’est rattachée à ce bail.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        if (editable)
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              TextButton(
                onPressed: () => onAction(LeaseActionKind.addParty),
                child: const Text('Ajouter une partie'),
              ),
            ],
          ),
      ],
    );
  }
}
