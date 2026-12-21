import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/section_card.dart';
import '../models/attestation.dart';
import '../viewmodels/attestations_viewmodel.dart';

class const AttestationForm({
  super.key,
  required final AttestationsViewModel viewModel,
  required final DateTime today,
  required final bool canIssue,
  required final VoidCallback onChooseLease,
  required final VoidCallback onSubmit,
}) extends StatelessWidget {
  Future<DateTime?> _pick(
    BuildContext context, {
    required DateTime initial,
    required DateTime first,
    required DateTime last,
  }) => showDatePicker(
    context: context,
    initialDate: initial.isBefore(first)
        ? first
        : (initial.isAfter(last) ? last : initial),
    firstDate: first,
    lastDate: last,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lease = viewModel.lease;
    final start = lease?.startsOn ?? DateTime(2000);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        if (lease == null)
          AppButton(
            label: 'Choisir un bail',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: onChooseLease,
          )
        else
          SectionCard(
            title: 'Bail',
            trailing: AppButton(
              label: 'Changer',
              style: AppButtonStyle.ghost,
              onPressed: onChooseLease,
            ),
            children: [
              KeyValueRow(label: 'Référence', value: lease.reference),
              if (lease.unitLabel case final unit?)
                KeyValueRow(label: 'Lot', value: unit),
              if (lease.tenantNames.isNotEmpty)
                KeyValueRow(
                  label: 'Locataires',
                  value: lease.tenantNames.join(', '),
                ),
              KeyValueRow(
                label: 'Début du bail',
                value: Formatters.dateLong(lease.startsOn),
              ),
            ],
          ),
        Text('Type d’attestation', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final type in AttestationType.values)
              AppChoiceChip(
                label: type.label,
                selected: type == viewModel.type,
                onSelected: () => viewModel.selectType(type),
              ),
          ],
        ),
        Text(
          viewModel.type.hint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.palette.textMuted,
          ),
        ),
        if (viewModel.type == AttestationType.rent) ...[
          AppButton(
            label: viewModel.start == null
                ? 'Début de la période'
                : 'Du ${Formatters.dateLong(viewModel.start!)}',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: () async {
              final picked = await _pick(
                context,
                initial: viewModel.start ?? today,
                first: start,
                last: today,
              );
              if (picked != null) viewModel.setPeriod(picked, viewModel.end);
            },
          ),
          AppButton(
            label: viewModel.end == null
                ? 'Fin de la période'
                : 'Au ${Formatters.dateLong(viewModel.end!)}',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: () async {
              final picked = await _pick(
                context,
                initial: viewModel.end ?? today,
                first: start,
                last: today,
              );
              if (picked != null) viewModel.setPeriod(viewModel.start, picked);
            },
          ),
          AppButton(
            label: 'Mois dernier',
            style: AppButtonStyle.ghost,
            onPressed: viewModel.useLastMonth,
          ),
        ] else
          AppButton(
            label: viewModel.asOf == null
                ? 'Situation à la date du jour'
                : 'Situation au ${Formatters.dateLong(viewModel.asOf!)}',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: () async {
              final picked = await _pick(
                context,
                initial: viewModel.asOf ?? today,
                first: start,
                last: today,
              );
              if (picked != null) viewModel.setAsOf(picked);
            },
          ),
        if (viewModel.formError case final message? when lease != null)
          Text(
            message,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.danger,
            ),
          ),
        AppButton(
          label: 'Générer l’attestation',
          expanded: true,
          loading: viewModel.busy,
          onPressed: canIssue && viewModel.canSubmit ? onSubmit : null,
        ),
      ],
    );
  }
}
