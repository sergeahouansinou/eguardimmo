import 'package:flutter/material.dart';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../models/commands.dart';
import '../models/payout_batch.dart';
import '../models/support.dart';
import '../viewmodels/batch_viewmodel.dart';
import 'execute_sheet.dart';
import 'reason_sheet.dart';

typedef ReportWrite = Future<bool> Function(
  Future<WriteResult> Function() action,
  String success,
);

/// Chaque écriture : saisie éventuelle, confirmation qui rappelle montant et
/// destinataire, puis envoi. Renoncer à une étape n'envoie rien.
class const BatchFlows(
  final BatchViewModel viewModel,
  final ReauthRunner reauth,
  final ReportWrite report,
  final DateTime Function() clock,
) {
  Future<void> toggle(
    BuildContext context,
    PayoutItem item,
    String name, {
    required bool include,
  }) async {
    await report(
      () => viewModel.toggle(item, include: include),
      include ? '$name inclus dans le lot.' : '$name exclu du lot.',
    );
  }

  Future<void> validate(BuildContext context, PayoutBatch batch) async {
    final included = (batch.items ?? const <PayoutItem>[])
        .where((item) => item.isIncluded)
        .length;
    final confirmed = await confirmAction(
      context,
      title: 'Valider le lot ${batch.title} ?',
      message:
          '$included virement${included > 1 ? 's' : ''} vers les comptes des mandants. '
          'Après validation, le lot ne se modifie plus : les virements sont à '
          'exécuter à la banque, puis à déclarer ici. Cette action est auditée.',
      confirmLabel: 'Valider le lot',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(() => viewModel.validate(reauth), 'Lot validé.');
    }
  }

  Future<void> cancel(BuildContext context, PayoutBatch batch) async {
    final reason = await showAppSheet<String>(
      context,
      builder: (_) => const ReasonSheet(
        title: 'Annuler le lot',
        label: 'Motif de l’annulation',
        placeholder: 'Ex. : compte du mandant à corriger',
      ),
    );
    if (reason == null || !context.mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Annuler le lot ${batch.title} ?',
      message:
          'Motif : « $reason ». Les mandants du lot redeviennent à reverser. '
          'Un lot dont un virement est exécuté ne peut pas être annulé.',
      confirmLabel: 'Annuler le lot',
      keepLabel: 'Conserver le lot',
    );
    if (confirmed) {
      await report(() => viewModel.cancel(reason, reauth), 'Lot annulé.');
    }
  }

  Future<void> execute(
    BuildContext context,
    PayoutItem item,
    String name,
  ) async {
    final command = await showAppSheet<ExecuteCommand>(
      context,
      builder: (_) => ExecuteSheet(
        today: clock(),
        askAccountChange: viewModel.accountChangedFor(item.id),
      ),
    );
    if (command == null || !context.mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Déclarer ce virement exécuté ?',
      message:
          '${item.net.text} à $name, ${_account(item)}, le '
          '${Formatters.dateLong(command.executedOn)}.'
          '${command.reference.isEmpty ? '' : ' Référence : ${command.reference}.'} '
          'La déclaration est irréversible ; un retour bancaire se déclare '
          'ensuite séparément.',
      confirmLabel: 'Confirmer le virement',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(
        () => viewModel.execute(item, command, reauth),
        'Virement déclaré exécuté.',
      );
    }
  }

  Future<void> fail(BuildContext context, PayoutItem item, String name) async {
    final reason = await showAppSheet<String>(
      context,
      builder: (_) => const ReasonSheet(
        title: 'Échec du virement',
        label: 'Motif de l’échec',
        placeholder: 'Ex. : IBAN refusé par la banque',
      ),
    );
    if (reason == null || !context.mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Déclarer l’échec de ce virement ?',
      message:
          '${item.net.text} à $name, ${_account(item)}. Motif : « $reason ». '
          'Le montant redevient à reverser.',
      confirmLabel: 'Confirmer l’échec',
      keepLabel: 'Revenir',
    );
    if (confirmed) {
      await report(
        () => viewModel.fail(item, reason, reauth),
        'Échec du virement enregistré.',
      );
    }
  }

  Future<void> returned(
    BuildContext context,
    PayoutItem item,
    String name,
  ) async {
    final reason = await showAppSheet<String>(
      context,
      builder: (_) => const ReasonSheet(
        title: 'Retour bancaire',
        label: 'Motif du retour',
        placeholder: 'Ex. : compte clôturé, virement rejeté',
      ),
    );
    if (reason == null || !context.mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Déclarer le retour de ce virement ?',
      message:
          '${item.net.text} versés à $name, ${_account(item)}, sont revenus. '
          'Motif : « $reason ». Le montant est repris au prochain reversement.',
      confirmLabel: 'Confirmer le retour',
      keepLabel: 'Revenir',
    );
    if (confirmed) {
      await report(
        () => viewModel.returned(item, reason, reauth),
        'Retour bancaire enregistré.',
      );
    }
  }

  String _account(PayoutItem item) => item.bankLast4 == null
      ? 'sans compte renseigné'
      : 'compte •••• ${item.bankLast4}';
}
