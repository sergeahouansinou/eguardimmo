import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../models/bank_line.dart';
import '../viewmodels/book_lines_viewmodel.dart';
import '../widgets/banking_common.dart';

class const BookLinesScreen({super.key, required final BankLine line})
    extends StatefulWidget {
  @override
  State<BookLinesScreen> createState() => _BookLinesScreenState();
}

class _BookLinesScreenState() extends State<BookLinesScreen> {
  String? _error;

  Future<void> _match(BookLinesViewModel viewModel) async {
    setState(() => _error = null);
    final result = await viewModel.match();
    if (!mounted) return;
    if (announce(
      context,
      result,
      'Mouvement associé.',
      onRefused: (message) => setState(() => _error = message),
    )) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<BookLinesViewModel>();
    final line = widget.line;
    final selected = viewModel.selected.length;
    return SubPageScaffold(
      title: 'Associer à une écriture',
      fallbackRoute: MoneyRoutes.bankLines,
      footer: AppButton(
        label: selected == 0
            ? 'Choisissez au moins une écriture'
            : 'Associer $selected écriture${selected > 1 ? 's' : ''}',
        expanded: true,
        loading: viewModel.busy,
        onPressed: selected == 0 ? null : () => _match(viewModel),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                Text(
                  '${line.title} · ${signedMoney(line.amount, line.direction)}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                ChoiceWrap(
                  children: [
                    AppChoiceChip(
                      label: 'Montant identique',
                      selected: viewModel.sameAmount,
                      onSelected: () =>
                          viewModel.setSameAmount(!viewModel.sameAmount),
                    ),
                  ],
                ),
                if (_error case final message?) InlineMessage(message: message),
              ],
            ),
          ),
          Expanded(
            child: AsyncBody<BookLinesData>(
              state: viewModel.state,
              onRetry: viewModel.load,
              isEmpty: (data) => data.items.isEmpty,
              emptyMessage:
                  'Aucune écriture à pointer ne correspond. Retirez le filtre '
                  '« Montant identique » pour en voir davantage.',
              builder: (context, data) => ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenGutter,
                ),
                children: [
                  for (final entry in data.items)
                    _Entry(
                      entry: entry,
                      selected: viewModel.selected.contains(entry.lineId),
                      onTap: () => viewModel.toggle(entry),
                    ),
                  if (data.nextCursor != null)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: AppButton(
                        label: 'Voir plus d’écritures',
                        style: AppButtonStyle.outline,
                        loading: viewModel.loadingMore,
                        onPressed: viewModel.loadMore,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _Entry({
  required final BookLine entry,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InfoCard(
        onTap: onTap,
        semanticLabel:
            '${selected ? 'Sélectionnée' : 'Non sélectionnée'} : ${entry.entryLabel}',
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? p.primary : p.textMuted,
              size: AppSpacing.icon,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.entryLabel, style: theme.textTheme.labelLarge),
                  Text(
                    '${entry.entryReference} · ${dayText(entry.entryDate)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(entry.amount.text, style: theme.textTheme.labelLarge),
          ],
        ),
      ),
    );
  }
}
