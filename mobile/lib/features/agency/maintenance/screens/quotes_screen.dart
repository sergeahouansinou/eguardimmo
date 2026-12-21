import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../models/intervention_parts.dart';
import '../models/quote_listing.dart';
import '../viewmodels/quotes_viewmodel.dart';

PillTone quoteTone(QuoteStatus status) => switch (status) {
  QuoteStatus.received => PillTone.warning,
  QuoteStatus.submitted => PillTone.info,
  QuoteStatus.accepted => PillTone.success,
  QuoteStatus.refused => PillTone.danger,
  QuoteStatus.expired || QuoteStatus.superseded => PillTone.neutral,
};

class const QuotesScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<QuotesViewModel>();
    return SubPageScaffold(
      title: 'Devis',
      fallbackRoute: RouteName.agencyMaintenanceHome,
      bottom: UnderlineTabs(
        labels: [for (final scope in QuoteScope.values) scope.label],
        selectedIndex: QuoteScope.values.indexOf(model.scope),
        onChanged: (index) => model.select(QuoteScope.values[index]),
      ),
      body: RefreshIndicator(
        onRefresh: model.load,
        child: AsyncBody<QuotesData>(
          state: model.state,
          onRetry: model.load,
          isEmpty: (data) => data.quotes.isEmpty,
          emptyMessage: 'Aucun devis dans cette sélection.',
          builder: (context, data) => ListView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              RuledGroup(
                children: [
                  for (final quote in data.quotes)
                    _QuoteRow(quote: quote, supplier: data.supplierOf(quote)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _QuoteRow({
  required final QuoteListing quote,
  required final String supplier,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final deadline = quote.approval?.decideBefore;
    return RegisterRow(
      title: supplier,
      amount: quote.totalGross.text,
      subtitle: [
        quote.reference,
        ?quote.interventionReference,
        'émis le ${Formatters.dateLong(quote.issuedOn)}',
      ].join(' · '),
      status: StatusPill(
        label: quote.status.label,
        tone: quoteTone(quote.status),
      ),
      note: deadline == null
          ? null
          : 'Réponse du propriétaire avant le ${Formatters.dateLong(deadline)}',
      onTap: () => _open(context),
    );
  }

  void _open(BuildContext context) {
    if (quote.status == QuoteStatus.received) {
      Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyQuoteSubmission,
        arguments: ResourceArgs(quote.id),
      );
      return;
    }
    final intervention = quote.interventionId;
    if (intervention == null) return;
    Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyIntervention,
      arguments: ResourceArgs(intervention, tab: 3),
    );
  }
}
