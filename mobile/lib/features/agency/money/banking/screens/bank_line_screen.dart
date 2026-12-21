import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/route_args.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/money_access.dart';
import '../../money_route_names.dart';
import '../banking_route_names.dart';
import '../models/bank_enums.dart';
import '../models/bank_line.dart';
import '../models/bank_match.dart';
import '../viewmodels/lines_viewmodels.dart';
import '../widgets/banking_common.dart';
import '../widgets/ignore_sheet.dart';
import '../widgets/reason_sheet.dart';

class const BankLineScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<BankLineViewModel>();
    final canWrite = canWriteDomain(context, MoneyDomain.banking);
    return SubPageScaffold(
      title: 'Mouvement bancaire',
      fallbackRoute: MoneyRoutes.bankLines,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<LineDetail>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, detail) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              _Header(detail: detail),
              const SizedBox(height: AppSpacing.md),
              _Facts(detail: detail),
              const SizedBox(height: AppSpacing.xl),
              if (detail.line.state == LineState.unmatched &&
                  detail.line.suggestion != null)
                _SuggestionCard(
                  suggestion: detail.line.suggestion!,
                  line: detail.line,
                  viewModel: viewModel,
                  canWrite: canWrite,
                ),
              if (detail.match case final match?)
                _MatchCard(
                  match: match,
                  viewModel: viewModel,
                  canWrite: canWrite,
                ),
              if (canWrite) ...[
                const SizedBox(height: AppSpacing.md),
                _Actions(detail: detail, viewModel: viewModel),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class const _Header({required final LineDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final line = detail.line;
    final theme = Theme.of(context);
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          Text(line.title, style: theme.textTheme.titleMedium),
          Text(
            signedMoney(line.amount, line.direction),
            style: theme.textTheme.headlineSmall,
          ),
          Text(
            [dayText(line.bookingDate), ?detail.account?.label].join(' · '),
            style: theme.textTheme.bodySmall,
          ),
          StatusPill(label: line.state.label, tone: toneOfState(line.state)),
        ],
      ),
    );
  }
}

class const _Facts({required final LineDetail detail}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final line = detail.line;
    return RuledFacts(
      children: [
        KeyValueRow(label: 'Libellé bancaire', value: line.label),
        if (line.bankReference case final reference?)
          KeyValueRow(label: 'Référence bancaire', value: reference),
        if (line.remittanceReference case final reference?)
          KeyValueRow(label: 'Référence de remise', value: reference),
        if (line.counterpartyName case final name?)
          KeyValueRow(
            label: 'Tiers',
            value: line.counterpartyLast4 == null
                ? name
                : '$name · •••• ${line.counterpartyLast4}',
          ),
        if (line.transactionCode case final code?)
          KeyValueRow(label: 'Code opération', value: code),
        if (line.valueDate case final day?)
          KeyValueRow(label: 'Date de valeur', value: dayText(day)),
        if (line.reversal)
          const KeyValueRow(
            label: 'Nature',
            value: 'Opération annulée par la banque',
          ),
        if (line.ignoreReason case final reason?)
          KeyValueRow(label: 'Motif', value: reason.label),
      ],
    );
  }
}

class const _SuggestionCard({
  required final BankSuggestion suggestion,
  required final BankLine line,
  required final BankLineViewModel viewModel,
  required final bool canWrite,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Suggestion'),
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Text(suggestion.action.label, style: theme.textTheme.labelLarge),
              StatusPill(
                label: suggestion.confidence.label,
                tone: toneOfConfidence(suggestion.confidence),
              ),
              for (final reason in suggestion.explanations)
                Text('• $reason', style: theme.textTheme.bodySmall),
              if (canWrite) ...[
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Accepter la suggestion',
                  expanded: true,
                  loading: viewModel.busy,
                  onPressed: () async {
                    final result = await viewModel.acceptSuggestion(suggestion);
                    if (context.mounted) {
                      announce(context, result, 'Suggestion acceptée.');
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class const _MatchCard({
  required final BankMatch match,
  required final BankLineViewModel viewModel,
  required final bool canWrite,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Pointage'),
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Text(match.kindLabel, style: theme.textTheme.labelLarge),
              if (match.createdAt case final at?)
                Text(
                  'Le ${dayText(at.toLocal())}',
                  style: theme.textTheme.bodySmall,
                ),
              for (final item in match.items)
                KeyValueRow(
                  label: item.isStatementLine
                      ? 'Ligne de relevé'
                      : 'Écriture comptable',
                  value: item.amount.text,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class const _Actions({
  required final LineDetail detail,
  required final BankLineViewModel viewModel,
}) extends StatelessWidget {
  Future<void> _run(
    BuildContext context,
    Future<WriteResult> Function() action,
    String success,
  ) async {
    final result = await action();
    if (context.mounted) announce(context, result, success);
  }

  @override
  Widget build(BuildContext context) {
    final line = detail.line;
    final match = detail.match;
    final buttons = <Widget>[
      if (line.state == LineState.unmatched) ...[
        AppButton(
          label: 'Associer à une écriture',
          style: AppButtonStyle.outline,
          onPressed: () => Navigator.pushNamed<Object?>(
            context,
            BankingRoutes.bookLines,
            arguments: ItemArgs<BankLine>(line),
          ).then((_) => viewModel.load()),
        ),
        AppButton(
          label: 'Frais bancaires',
          style: AppButtonStyle.ghost,
          loading: viewModel.busy,
          onPressed: () async {
            final confirmed = await confirmAction(
              context,
              title: 'Comptabiliser en frais bancaires ?',
              message: 'Une écriture de frais bancaires est créée pour ce mouvement.',
              confirmLabel: 'Comptabiliser',
              keepLabel: 'Annuler',
              destructive: false,
            );
            if (confirmed && context.mounted) {
              await _run(
                context,
                () => viewModel.bankCharges(line),
                'Frais bancaires comptabilisés.',
              );
            }
          },
        ),
        AppButton(
          label: 'Ignorer',
          style: AppButtonStyle.ghost,
          loading: viewModel.busy,
          onPressed: () async {
            final reason = await askIgnoreReason(context);
            if (reason != null && context.mounted) {
              await _run(
                context,
                () => viewModel.ignore(line, reason),
                'Mouvement ignoré : ${reason.label.toLowerCase()}.',
              );
            }
          },
        ),
      ],
      if (line.state == LineState.ignored)
        AppButton(
          label: 'Restaurer le mouvement',
          style: AppButtonStyle.outline,
          loading: viewModel.busy,
          onPressed: () => _run(
            context,
            () => viewModel.restore(line),
            'Mouvement restauré.',
          ),
        ),
      if (line.state == LineState.matched && match != null && !match.isUndone)
        AppButton(
          label: 'Annuler le pointage',
          style: AppButtonStyle.dangerOutline,
          loading: viewModel.busy,
          onPressed: () async {
            final reason = await askReason(
              context,
              title: 'Annuler le pointage ?',
              hint: 'Le mouvement redevient à pointer.',
              confirmLabel: 'Annuler le pointage',
            );
            if (reason != null && context.mounted) {
              await _run(
                context,
                () => viewModel.undo(match, reason),
                'Pointage annulé.',
              );
            }
          },
        ),
    ];
    return ActionRow(alignment: WrapAlignment.start, children: buttons);
  }
}
