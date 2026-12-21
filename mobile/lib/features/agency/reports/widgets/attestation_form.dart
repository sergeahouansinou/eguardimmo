import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/section_card.dart';
import '../../compliance/widgets/form_fields.dart' show SelectField;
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
          SelectField(
            label: 'Bail',
            placeholder: 'Choisir un bail',
            onTap: onChooseLease,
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
          SelectField(
            label: 'Début de la période',
            placeholder: 'Choisir une date',
            icon: Icons.calendar_today_outlined,
            value: viewModel.start == null
                ? null
                : Formatters.dateLong(viewModel.start!),
            onTap: () async {
              final picked = await _pick(
                context,
                initial: viewModel.start ?? today,
                first: start,
                last: today,
              );
              if (picked != null) viewModel.setPeriod(picked, viewModel.end);
            },
          ),
          SelectField(
            label: 'Fin de la période',
            placeholder: 'Choisir une date',
            icon: Icons.calendar_today_outlined,
            value: viewModel.end == null
                ? null
                : Formatters.dateLong(viewModel.end!),
            onTap: () async {
              final picked = await _pick(
                context,
                initial: viewModel.end ?? today,
                first: start,
                last: today,
              );
              if (picked != null) viewModel.setPeriod(viewModel.start, picked);
            },
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: viewModel.useLastMonth,
              child: const Text('Mois dernier'),
            ),
          ),
        ] else
          SelectField(
            label: 'Date de la situation',
            placeholder: 'Situation à la date du jour',
            icon: Icons.calendar_today_outlined,
            value: viewModel.asOf == null
                ? null
                : Formatters.dateLong(viewModel.asOf!),
            onTap: () async {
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
