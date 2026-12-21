import 'package:flutter/material.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../models/intervention_parts.dart';
import '../../../widgets/intervention_flows.dart';
import '../models/quote_args.dart';
import '../viewmodels/intervention_work_actions.dart';

class const QuoteFlows(
  final InterventionWorkActions work,
  final ReportWrite report,
  final Future<void> Function() reload,
  final String interventionId,
) {
  Future<void> create(BuildContext context) async {
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyInterventionQuoteForm,
      arguments: QuoteFormArgs(interventionId),
    );
    await reload();
  }

  Future<void> edit(BuildContext context, InterventionQuote quote) async {
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyInterventionQuoteForm,
      arguments: QuoteFormArgs(interventionId, quoteId: quote.id),
    );
    await reload();
  }

  Future<void> compare(BuildContext context) async {
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyInterventionQuoteCompare,
      arguments: ResourceArgs(interventionId),
    );
    await reload();
  }

  Future<void> submit(BuildContext context, InterventionQuote quote) async {
    final confirmed = await confirmAction(
      context,
      title: 'Soumettre ce devis au propriétaire ?',
      message:
          'Devis ${quote.reference} de ${quote.totalGross.text} TTC. S’il dépasse le plafond du mandat, une demande d’accord est envoyée au propriétaire (réponse sous 48 h).',
      confirmLabel: 'Confirmer la soumission',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(() => work.submitQuote(quote.id), 'Devis soumis.');
    }
  }

  Future<void> refuse(BuildContext context, InterventionQuote quote) async {
    final confirmed = await confirmAction(
      context,
      title: 'Refuser ce devis ?',
      message:
          'Devis ${quote.reference} de ${quote.totalGross.text} TTC. Les demandes d’accord ouvertes sont retirées.',
      confirmLabel: 'Confirmer le refus du devis',
      keepLabel: 'Revenir',
    );
    if (confirmed) {
      await report(() => work.refuseQuote(quote.id), 'Devis refusé.');
    }
  }
}
