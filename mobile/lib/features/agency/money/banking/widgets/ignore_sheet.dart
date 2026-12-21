import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../models/bank_enums.dart';

Future<IgnoreReason?> askIgnoreReason(BuildContext context) =>
    showAppSheet<IgnoreReason>(context, builder: (_) => const _IgnoreForm());

class const _IgnoreForm() extends StatefulWidget {
  @override
  State<_IgnoreForm> createState() => _IgnoreFormState();
}

class _IgnoreFormState() extends State<_IgnoreForm> {
  IgnoreReason? _reason;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      Text(
        'Ignorer ce mouvement',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      Text(
        'Un mouvement ignoré n’est plus proposé au pointage ; vous pourrez le restaurer.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      ChoiceWrap(
        children: [
          for (final reason in IgnoreReason.values)
            AppChoiceChip(
              label: reason.label,
              selected: _reason == reason,
              onSelected: () => setState(() => _reason = reason),
            ),
        ],
      ),
      AppButton(
        label: 'Ignorer le mouvement',
        expanded: true,
        onPressed: _reason == null
            ? null
            : () => Navigator.pop(context, _reason),
      ),
    ],
  );
}
