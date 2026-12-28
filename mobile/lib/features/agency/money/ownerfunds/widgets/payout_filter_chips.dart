import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../forms/select_field.dart';
import '../models/owner_funds_enums.dart';
import '../models/support.dart';

class const ActiveOnlyChips({
  super.key,
  required final bool activeOnly,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: ChoiceWrap(
      children: [
        AppChoiceChip(
          label: 'Actives',
          selected: activeOnly,
          onSelected: () => onChanged(true),
        ),
        AppChoiceChip(
          label: 'Toutes',
          selected: !activeOnly,
          onSelected: () => onChanged(false),
        ),
      ],
    ),
  );
}

class const MonthChips({
  super.key,
  required final List<String> months,
  required final String? selected,
  required final ValueChanged<String?> onChanged,
  final bool allowAll = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: SelectField<String?>(
      label: 'Mois',
      value: selected,
      onChanged: onChanged,
      options: [
        if (allowAll) const SelectOption(value: null, label: 'Tous les mois'),
        for (final month in months)
          SelectOption(value: month, label: monthLabel(month)),
      ],
    ),
  );
}

class const RequestStatusChips({
  super.key,
  required final RequestStatus selected,
  required final ValueChanged<RequestStatus> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: SelectField<RequestStatus>(
      label: 'Statut',
      value: selected,
      onChanged: (status) => onChanged(status!),
      options: [
        for (final status in const [
          RequestStatus.pending,
          RequestStatus.approved,
          RequestStatus.rejected,
          RequestStatus.expired,
        ])
          SelectOption(value: status, label: status.label),
      ],
    ),
  );
}
