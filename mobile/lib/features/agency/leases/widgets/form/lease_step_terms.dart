import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../forms/select_field.dart';
import '../../../forms/toggle_field.dart';
import '../../models/lease_draft.dart';
import '../../models/lease_regime.dart';
import '../../viewmodels/lease_form_viewmodel.dart';
import 'lease_text_field.dart';

class const LeaseStepTerms({
  super.key,
  required final LeaseFormViewModel viewModel,
  required final List<TermOption> components,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    final regime = draft.regime;
    final used = {for (final term in draft.terms) term.term.id};
    final available = [
      for (final component in components)
        if (!used.contains(component.id)) component,
    ];
    final cap = regime?.defaults.depositCapMonths;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        Text(
          'Les montants sont saisis en ${regime?.currency ?? 'devise du bail'}. '
          'Un loyer en vigueur à la date de début est nécessaire pour signer.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: context.palette.textMuted),
        ),
        if (cap != null)
          InlineMessage(
            message: cap == 0
                ? 'Ce régime interdit le dépôt de garantie.'
                : 'Dépôt de garantie : $cap mois de loyer au plus.',
            tone: PillTone.info,
          ),
        const SectionLabel(title: 'Composantes'),
        if (draft.terms.isEmpty)
          Text(
            'Aucune composante ajoutée.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        for (var i = 0; i < draft.terms.length; i++)
          _TermBlock(
            key: ValueKey(draft.terms[i].term.id),
            viewModel: viewModel,
            term: draft.terms[i],
            index: i,
          ),
        ActionRow(
          alignment: WrapAlignment.start,
          children: [
            TextButton(
              onPressed: available.isEmpty
                  ? null
                  : () async {
                      final picked = await showSelectSheet<TermOption>(
                        context,
                        title: 'Ajouter une composante',
                        options: [
                          for (final component in available)
                            SelectOption(
                              value: component,
                              label: component.label,
                            ),
                        ],
                      );
                      if (picked == null) return;
                      viewModel.update(
                        (d) => d.terms = [
                          ...d.terms,
                          DraftTerm(
                            term: picked.value,
                            indexed: picked.value.isRent,
                          ),
                        ],
                        clears: 'terms',
                      );
                    },
              child: const Text('Ajouter une composante'),
            ),
          ],
        ),
      ],
    );
  }
}

class const _TermBlock({
  super.key,
  required final LeaseFormViewModel viewModel,
  required final DraftTerm term,
  required final int index,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: context.palette.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            ActionRow(
              children: [
                Text(term.term.label, style: theme.textTheme.labelLarge),
                TextButton(
                  onPressed: () => viewModel.update(
                    (d) => d.terms = [
                      for (final line in d.terms)
                        if (line != term) line,
                    ],
                    clears: 'terms',
                  ),
                  child: const Text('Retirer'),
                ),
              ],
            ),
            LeaseTextField(
              label: 'Montant (${viewModel.draft.regime?.currency ?? ''})',
              placeholder: viewModel.draft.decimals == 0 ? '850' : '850,00',
              initial: term.amountText,
              keyboardType: decimalKeyboard,
              errorText: viewModel.errorOf('terms.$index.amount'),
              onChanged: (value) => term.amountText = value,
            ),
            if (!term.term.isDeposit)
              ToggleField(
                label: 'Indexé',
                hint: 'Autorise la révision de cette composante par indice.',
                value: term.indexed,
                onChanged: (value) =>
                    viewModel.update((_) => term.indexed = value),
              ),
          ],
        ),
      ),
    );
  }
}
