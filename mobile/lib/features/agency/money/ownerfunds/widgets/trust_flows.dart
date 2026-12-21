import 'package:flutter/material.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../models/commands.dart';
import '../models/support.dart';
import '../models/trust.dart';
import '../viewmodels/trust_viewmodel.dart';
import 'batch_flows.dart';
import 'movement_sheets.dart';

/// Saisie, confirmation (montant, date, référence rappelés) puis envoi des
/// mouvements du compte de tiers.
class const TrustFlows(
  final TrustViewModel viewModel,
  final ReauthRunner reauth,
  final ReportWrite report,
  final String currency,
  final DateTime Function() clock,
) {
  Future<void> deposit(BuildContext context) async {
    final command = await showAppSheet<TrustMovementCommand>(
      context,
      builder: (_) => TrustMovementSheet(
        title: 'Déclarer un apport sur fonds propres',
        currency: currency,
        today: clock(),
        referenceRequired: true,
        amountLabel: 'Montant apporté',
      ),
    );
    if (command == null || !context.mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Déclarer cet apport ?',
      message:
          '${Money(command.amountMinor, currency).text} versés sur le compte '
          'de tiers le ${Formatters.dateLong(command.executedOn)}, référence '
          '« ${command.reference} ». Il reste à confirmer, par un autre '
          'validateur si la politique l’exige.',
      confirmLabel: 'Déclarer l’apport',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(
        () => viewModel.requestDeposit(command, reauth),
        'Apport déclaré, en attente de confirmation.',
      );
    }
  }

  Future<void> confirm(BuildContext context, TrustDeposit deposit) async {
    final confirmed = await confirmAction(
      context,
      title: 'Confirmer cet apport ?',
      message:
          '${deposit.amount.text} reçus le ${Formatters.dateLong(deposit.executedOn)}, '
          'référence « ${deposit.bankReference} ». Le fonds de tiers est '
          'crédité de ce montant : vérifiez-le sur le relevé bancaire.',
      confirmLabel: 'Confirmer l’apport',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(
        () => viewModel.confirmDeposit(deposit, reauth),
        'Apport confirmé.',
      );
    }
  }

  Future<void> withdraw(BuildContext context) async {
    final command = await showAppSheet<TrustMovementCommand>(
      context,
      builder: (_) => TrustMovementSheet(
        title: 'Prélever des honoraires',
        currency: currency,
        today: clock(),
        referenceRequired: false,
        amountLabel: 'Montant prélevé',
      ),
    );
    if (command == null || !context.mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Prélever ces honoraires ?',
      message:
          '${Money(command.amountMinor, currency).text} sortent du compte de '
          'tiers vers le compte de l’agence le '
          '${Formatters.dateLong(command.executedOn)}. Le serveur refuse un '
          'prélèvement supérieur aux honoraires dus.',
      confirmLabel: 'Prélever',
      keepLabel: 'Revenir',
    );
    if (confirmed) {
      await report(
        () => viewModel.withdrawFees(command, reauth),
        'Prélèvement enregistré.',
      );
    }
  }
}
