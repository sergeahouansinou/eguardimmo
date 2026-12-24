import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../models/credit_note_filters.dart';
import 'choice_parts.dart';

/// Feuille « Filtrer les avoirs » : type, envoi et tri ; renvoie les filtres
/// appliqués, null si la feuille est fermée sans appliquer.
Future<CreditNoteFilters?> showCreditNoteFilterSheet(
  BuildContext context,
  CreditNoteFilters current,
) => showAppSheet<CreditNoteFilters>(
  context,
  builder: (_) => _FilterSheet(initial: current),
);

class const _FilterSheet({required final CreditNoteFilters initial})
    extends StatefulWidget {
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState() extends State<_FilterSheet> {
  late CreditNoteFilters _filters = widget.initial;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget field(String label, Widget control) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          control,
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Filtrer les avoirs', style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        field(
          'Type d’avoir',
          SegmentedChoice<CreditTypeFilter>(
            options: [
              for (final type in CreditTypeFilter.values) (type.label, type),
            ],
            selected: _filters.type,
            onChanged: (type) =>
                setState(() => _filters = _filters.copyWith(type: type)),
          ),
        ),
        field(
          'Envoi au destinataire',
          SegmentedChoice<CreditSendFilter>(
            options: [
              for (final send in CreditSendFilter.values) (send.label, send),
            ],
            selected: _filters.sending,
            onChanged: (send) =>
                setState(() => _filters = _filters.copyWith(sending: send)),
          ),
        ),
        field(
          'Tri par date d’émission',
          SegmentedChoice<bool>(
            options: const [
              ('Récent d’abord', true),
              ('Ancien d’abord', false),
            ],
            selected: _filters.newestFirst,
            onChanged: (newest) => setState(
              () => _filters = _filters.copyWith(newestFirst: newest),
            ),
          ),
        ),
        SplitActions(
          left: AppButton(
            label: 'Réinitialiser',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: () => setState(
              () => _filters = const CreditNoteFilters().copyWith(
                query: _filters.query,
              ),
            ),
          ),
          right: AppButton(
            label: 'Appliquer',
            expanded: true,
            onPressed: () => Navigator.of(context).pop(_filters),
          ),
        ),
      ],
    );
  }
}
