import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../forms/toggle_field.dart';
import '../../widgets/date_field.dart';
import '../models/ledger_options.dart';
import 'ledger_text_action.dart';

/// Filtres de période du grand livre : renvoie les réglages à appliquer.
Future<LedgerOptions?> showLedgerFilterSheet(
  BuildContext context, {
  required LedgerOptions options,
  required LedgerOptions defaults,
  required bool chargesAvailable,
}) => showAppSheet<LedgerOptions>(
  context,
  builder: (_) => _FilterForm(
    options: options,
    defaults: defaults,
    chargesAvailable: chargesAvailable,
  ),
);

class const _FilterForm({
  required final LedgerOptions options,
  required final LedgerOptions defaults,
  required final bool chargesAvailable,
}) extends StatefulWidget {
  @override
  State<_FilterForm> createState() => _FilterFormState();
}

class _FilterFormState() extends State<_FilterForm> {
  late LedgerOptions _draft = widget.options;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Filtres de période',
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ),
            Flexible(
              child: LedgerTextAction(
                icon: Icons.restart_alt_rounded,
                label: 'Réinitialiser',
                onPressed: () => setState(() => _draft = widget.defaults),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final from = DateField(
              label: 'Du',
              value: _draft.from,
              firstDate: DateTime(2000),
              lastDate: DateTime(DateTime.now().year + 1),
              onChanged: (day) =>
                  setState(() => _draft = _draft.copyWith(from: day)),
            );
            final to = DateField(
              label: 'Au',
              value: _draft.to,
              firstDate: DateTime(2000),
              lastDate: DateTime(DateTime.now().year + 1),
              onChanged: (day) =>
                  setState(() => _draft = _draft.copyWith(to: day)),
            );
            if (constraints.maxWidth < 300 || textScale > 1.3) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  from,
                  const SizedBox(height: AppSpacing.md),
                  to,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: from),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: to),
              ],
            );
          },
        ),
        if (_draft.periodIsInvalid)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Semantics(
              liveRegion: true,
              child: Text(
                'La date de début doit précéder la date de fin.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        ToggleField(
          label: 'Inclure les frais de recouvrement',
          value: _draft.fees,
          onChanged: (value) =>
              setState(() => _draft = _draft.copyWith(fees: value)),
        ),
        if (widget.chargesAvailable)
          ToggleField(
            label: 'Inclure les charges (dépenses)',
            value: _draft.charges,
            onChanged: (value) =>
                setState(() => _draft = _draft.copyWith(charges: value)),
          ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Générer le grand livre',
          expanded: true,
          onPressed: _draft.periodIsInvalid
              ? null
              : () => Navigator.of(context).pop(_draft),
        ),
      ],
    );
  }
}
