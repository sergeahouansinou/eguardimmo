import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../models/bank_account.dart';
import '../models/bank_enums.dart';
import '../models/line_filter.dart';

Future<LineFilter?> showLineFilterSheet(
  BuildContext context, {
  required LineFilter filter,
  required List<BankAccount> accounts,
}) => showAppSheet<LineFilter>(
  context,
  builder: (_) => _LineFilterForm(filter: filter, accounts: accounts),
);

class const _LineFilterForm({
  required final LineFilter filter,
  required final List<BankAccount> accounts,
}) extends StatefulWidget {
  @override
  State<_LineFilterForm> createState() => _LineFilterFormState();
}

class _LineFilterFormState() extends State<_LineFilterForm> {
  late LineFilter _filter = widget.filter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Text('Filtres', style: theme.textTheme.titleLarge),
        Text('Sens', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            AppChoiceChip(
              label: 'Tous',
              selected: _filter.direction == null,
              onSelected: () => setState(
                () => _filter = _filter.copyWith(direction: () => null),
              ),
            ),
            for (final direction in Direction.values)
              AppChoiceChip(
                label: switch (direction) {
                  Direction.credit => 'Encaissements',
                  Direction.debit => 'Décaissements',
                },
                selected: _filter.direction == direction,
                onSelected: () => setState(
                  () => _filter = _filter.copyWith(direction: () => direction),
                ),
              ),
          ],
        ),
        Text('Période', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final period in LinePeriod.values)
              AppChoiceChip(
                label: period.label,
                selected: _filter.period == period,
                onSelected: () =>
                    setState(() => _filter = _filter.copyWith(period: period)),
              ),
          ],
        ),
        if (widget.accounts.length > 1) ...[
          Text('Compte', style: theme.textTheme.labelLarge),
          ChoiceWrap(
            children: [
              AppChoiceChip(
                label: 'Tous',
                selected: _filter.accountId == null,
                onSelected: () => setState(
                  () => _filter = _filter.copyWith(accountId: () => null),
                ),
              ),
              for (final account in widget.accounts)
                AppChoiceChip(
                  label: account.label,
                  selected: _filter.accountId == account.id,
                  onSelected: () => setState(
                    () =>
                        _filter = _filter.copyWith(accountId: () => account.id),
                  ),
                ),
            ],
          ),
        ],
        AppButton(
          label: 'Appliquer',
          expanded: true,
          onPressed: () => Navigator.pop(context, _filter),
        ),
        AppButton(
          label: 'Réinitialiser',
          style: AppButtonStyle.ghost,
          expanded: true,
          onPressed: () => Navigator.pop(
            context,
            LineFilter(tab: _filter.tab, statementId: _filter.statementId),
          ),
        ),
      ],
    );
  }
}
