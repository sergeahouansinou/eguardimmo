import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/mandate.dart';
import '../models/mandate_enums.dart';
import '../models/mandate_overview.dart';

class const MandateUnitsSection({
  super.key,
  required final Mandate mandate,
  required final MandateOverview? overview,
  required final bool canWrite,
  required final bool busy,
  required final VoidCallback onAdd,
  required final ValueChanged<MandateUnitLine> onRemove,
  required final ValueChanged<MandateUnitLine> onEnd,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final status = mandate.status;
    final editable = canWrite && !mandate.isArchived;
    final canAdd =
        editable && (status == MandateStatus.draft || status.isRunning);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          title: 'Biens couverts',
          children: [
            for (final line in mandate.units)
              _UnitRow(
                line: line,
                letting: line.unitId == null
                    ? null
                    : overview?.lettingOf(line.unitId!),
                onRemove: editable && status == MandateStatus.draft
                    ? () => onRemove(line)
                    : null,
                onEnd: editable && status.isRunning && !line.isEnded
                    ? () => onEnd(line)
                    : null,
                busy: busy,
              ),
          ],
        ),
        if (canAdd) ...[
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: busy ? null : onAdd,
              child: const Text('Ajouter un bien'),
            ),
          ),
        ],
      ],
    );
  }
}

class const _UnitRow({
  required final MandateUnitLine line,
  required final MandateLetting? letting,
  required final VoidCallback? onRemove,
  required final VoidCallback? onEnd,
  required final bool busy,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final detail = [
      'Depuis le ${Formatters.dateLong(line.validFrom)}',
      if (line.endDate case final end?) 'jusqu’au ${Formatters.dateLong(end)}',
      if (letting != null && !letting!.vacant && letting!.tenants.isNotEmpty)
        letting!.tenants.join(', '),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RegisterRow(
          title: line.label,
          subtitle: detail,
          amount: letting?.rent?.text,
          status: switch (letting) {
            null =>
              line.isEnded
                  ? const StatusPill(label: 'Couverture terminée')
                  : null,
            MandateLetting(vacant: true) => const StatusPill(label: 'Vacant'),
            MandateLetting(inDebt: true) => const StatusPill(
              label: 'Impayé',
              tone: PillTone.danger,
            ),
            _ => const StatusPill(label: 'Loué', tone: PillTone.success),
          },
        ),
        if (onRemove != null || onEnd != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.md),
              child: TextButton(
                onPressed: busy ? null : (onRemove ?? onEnd),
                child: Text(
                  onRemove != null
                      ? 'Retirer du brouillon'
                      : 'Mettre fin à la couverture',
                ),
              ),
            ),
          ),
      ],
    );
  }
}
