import 'package:flutter/material.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../models/agency_intervention.dart';
import '../../../models/intervention_detail.dart';
import '../../../widgets/intervention_flows.dart';
import '../models/detail_commands.dart';
import '../viewmodels/intervention_work_actions.dart';
import '../widgets/invoice_sheets.dart';

class const InvoiceFlows(
  final InterventionWorkActions work,
  final ReportWrite report,
  final Future<void> Function() reload,
  final String interventionId,
) {
  Future<void> create(BuildContext context) async {
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyInterventionInvoiceForm,
      arguments: ResourceArgs(interventionId),
    );
    await reload();
  }

  Future<void> cancel(BuildContext context, InterventionInvoice invoice) async {
    final confirmed = await confirmAction(
      context,
      title: 'Annuler cette facture ?',
      message:
          'La facture ${invoice.number} de ${invoice.totalGross.text} est annulée et son écriture contrepassée.',
      confirmLabel: 'Confirmer l’annulation de la facture',
    );
    if (confirmed) {
      await report(() => work.cancelInvoice(invoice.id), 'Facture annulée.');
    }
  }

  Future<void> allocate(
    BuildContext context,
    InterventionInvoice invoice,
  ) async {
    final command = await showAppSheet<AllocationCommand>(
      context,
      builder: (_) => AllocationSheet(invoice: invoice),
    );
    if (command == null || !context.mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Imputer cette part ?',
      message:
          '${Formatters.money(command.share, currency: invoice.totalGross.currency)} de la facture ${invoice.number} sont imputés à : ${command.target.label}.',
      confirmLabel: 'Confirmer l’imputation',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(
        () => work.allocate(invoice.id, command),
        'Facture imputée.',
      );
    }
  }

  Future<void> cancelAllocation(
    BuildContext context,
    InvoiceAllocation allocation,
  ) async {
    final confirmed = await confirmAction(
      context,
      title: 'Annuler cette imputation ?',
      message:
          'L’imputation de ${allocation.share.text} (${allocation.target.label}) est contrepassée.',
      confirmLabel: 'Confirmer l’annulation de l’imputation',
    );
    if (confirmed) {
      await report(
        () => work.cancelAllocation(allocation.id),
        'Imputation annulée.',
      );
    }
  }

  Future<void> pay(BuildContext context, InterventionInvoice invoice) async {
    final command = await showAppSheet<PaymentCommand>(
      context,
      builder: (_) => PaymentSheet(invoice: invoice),
    );
    if (command == null || !context.mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Enregistrer ce règlement ?',
      message:
          '${Formatters.money(command.amount, currency: invoice.totalGross.currency)} par ${command.method.label.toLowerCase()} le ${Formatters.dateLong(command.paidOn)} pour la facture ${invoice.number}.${command.ownFundsAdvance ? ' Avance sur les fonds propres de l’agence.' : ''}',
      confirmLabel: 'Confirmer le règlement',
      keepLabel: 'Revenir',
    );
    if (confirmed) {
      await report(
        () => work.pay(invoice.id, command),
        'Règlement enregistré.',
      );
    }
  }

  Future<void> cancelPayment(
    BuildContext context,
    InvoicePayment payment,
  ) async {
    final confirmed = await confirmAction(
      context,
      title: 'Annuler ce règlement ?',
      message:
          'Le règlement de ${payment.amount.text} du ${Formatters.dateLong(payment.paidOn)} est contrepassé.',
      confirmLabel: 'Confirmer l’annulation du règlement',
    );
    if (confirmed) {
      await report(() => work.cancelPayment(payment.id), 'Règlement annulé.');
    }
  }

  static bool canCreate(InterventionDetail detail) =>
      detail.supplierPartyId != null &&
      (detail.status == InterventionStatus.completed ||
          detail.status == InterventionStatus.invoiced);
}
