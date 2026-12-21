import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/form_sheet.dart';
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
    child: ChoiceWrap(
      children: [
        if (allowAll)
          AppChoiceChip(
            label: 'Tous les mois',
            selected: selected == null,
            onSelected: () => onChanged(null),
          ),
        for (final month in months)
          AppChoiceChip(
            label: monthLabel(month),
            selected: month == selected,
            onSelected: () => onChanged(month),
          ),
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
    child: ChoiceWrap(
      children: [
        for (final status in const [
          RequestStatus.pending,
          RequestStatus.approved,
          RequestStatus.rejected,
          RequestStatus.expired,
        ])
          AppChoiceChip(
            label: status.label,
            selected: status == selected,
            onSelected: () => onChanged(status),
          ),
      ],
    ),
  );
}
