import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/intervention_parts.dart';
import '../models/quote_listing.dart';
import '../viewmodels/quotes_viewmodel.dart';

String _quantity(int milli) {
  final whole = milli ~/ 1000;
  final fraction = (milli % 1000)
      .toString()
      .padLeft(3, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return fraction.isEmpty ? '$whole' : '$whole,$fraction';
}

class const QuoteSubmissionScreen({super.key}) extends StatefulWidget {
  @override
  State<QuoteSubmissionScreen> createState() => _QuoteSubmissionScreenState();
}

class _QuoteSubmissionScreenState() extends State<QuoteSubmissionScreen> {
  String? _refusal;

  Future<void> _submit(QuoteSubmissionViewModel model) async {
    setState(() => _refusal = null);
    final result = await model.submit();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Devis soumis au propriétaire.')),
        );
      case WriteRefused(:final message):
        setState(() => _refusal = message);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<QuoteSubmissionViewModel>();
    final submission = model.state.dataOrNull;
    final canSubmit = submission?.status == QuoteStatus.received;
    return SubPageScaffold(
      title: 'Soumettre un devis',
      fallbackRoute: RouteName.agencyQuotes,
      footer: canSubmit
          ? AppButton(
              label: 'Soumettre au propriétaire',
              expanded: true,
              loading: model.busy,
              onPressed: () => _submit(model),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: model.load,
        child: AsyncBody<QuoteSubmission>(
          state: model.state,
          onRetry: model.load,
          builder: (context, data) => _Preview(
            data: data,
            refusal: _refusal,
            onOpenIntervention: () => Navigator.pushNamed<Object?>(
              context,
              RouteName.agencyIntervention,
              arguments: ResourceArgs(data.interventionId, tab: 3),
            ),
          ),
        ),
      ),
    );
  }
}

class const _Preview({
  required final QuoteSubmission data,
  required final VoidCallback onOpenIntervention,
  final String? refusal,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ceiling = data.ceiling;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Text(data.interventionTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        RuledFacts(
          children: [
            KeyValueRow(label: 'Devis', value: data.reference),
            KeyValueRow(
              label: 'Statut',
              value: data.status.label,
              tone: data.status == QuoteStatus.accepted
                  ? PillTone.success
                  : null,
            ),
            if (data.supplierName case final name?)
              KeyValueRow(label: 'Prestataire', value: name),
            if (data.mandantName case final name?)
              KeyValueRow(label: 'Propriétaire', value: name),
            if (data.mandateReference case final reference?)
              KeyValueRow(label: 'Mandat', value: reference),
            if (data.validUntil case final date?)
              KeyValueRow(
                label: 'Valable jusqu’au',
                value: Formatters.dateLong(date),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionLabel(title: 'Lignes du devis'),
        RuledGroup(
          children: [
            for (final line in data.lines)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(line.label, style: theme.textTheme.labelLarge),
                          Text(
                            '${_quantity(line.quantityMilli)}'
                            '${line.unit == null ? '' : ' ${line.unit}'}'
                            ' × ${line.unitPrice.text}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(line.gross.text, style: theme.textTheme.labelLarge),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        RuledFacts(
          children: [
            KeyValueRow(label: 'Total HT', value: data.totalNet.text),
            KeyValueRow(label: 'Taxes', value: data.totalTax.text),
            KeyValueRow(
              label: 'Total TTC',
              value: data.totalGross.text,
              emphasized: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        if (ceiling.requiresApproval)
          InlineMessage(
            message: ceiling.exceededBy == null
                ? 'Ce devis dépasse le plafond du mandat : l’accord du propriétaire est demandé.'
                : 'Ce devis dépasse le plafond du mandat de '
                      '${ceiling.exceededBy!.text} : l’accord du propriétaire '
                      'est demandé, il a ${data.responseDeadlineHours} h pour répondre.',
            tone: PillTone.warning,
          )
        else
          InlineMessage(
            message: ceiling.amount == null
                ? 'Aucun plafond ne s’applique : le devis peut être accepté directement.'
                : 'Sous le plafond du mandat (${ceiling.amount!.text}) : '
                      'engagés avec ce devis, ${ceiling.committedWithQuote.text}.',
            tone: PillTone.info,
          ),
        if (data.message case final text?) ...[
          const SizedBox(height: AppSpacing.md),
          Text('Message du prestataire', style: theme.textTheme.labelLarge),
          Text(text),
        ],
        if (data.nextPayoutOn case final date?) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Prochain reversement au propriétaire : ${Formatters.dateLong(date)}.',
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (refusal case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(message: message),
        ],
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Ouvrir l’intervention',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: onOpenIntervention,
        ),
      ],
    );
  }
}
