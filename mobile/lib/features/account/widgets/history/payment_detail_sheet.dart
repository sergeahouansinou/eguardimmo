import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../../tenant/models/online_payment.dart';
import '../../models/payment_history.dart';
import '../../utils/account_dates.dart';
import '../../utils/payment_failure.dart';
import 'payment_status_style.dart';

/// Feuille de détail d'un paiement (maquette 49). [onCancel] et [onReceipt]
/// s'exécutent après la fermeture de la feuille ; l'annulation n'est offerte
/// que si le serveur la déclare possible (`cancellable`).
Future<void> showPaymentDetail(
  BuildContext context, {
  required PaymentEntry entry,
  required VoidCallback onCancel,
  required VoidCallback onReceipt,
}) {
  final payment = entry.payment;
  final code = payment.failureCode;
  final confirmed = payment.confirmedAt;
  return showPlancheSheet<void>(
    context,
    title: entry.title,
    subtitle: entry.place,
    builder: (sheet) {
      void close() => Navigator.of(sheet).pop();
      return PlancheSheetPanel(
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  payment.amount.text,
                  style: PlancheText.amt.copyWith(
                    fontSize: 20,
                    height: 28 / 20,
                  ),
                ),
              ),
              Flexible(
                child: PlancheBadge(
                  label: payment.status.shortLabel,
                  tone: payment.status.tone,
                ),
              ),
            ],
          ),
          PlancheKeyValue(
            label: 'Mode de paiement',
            value: payment.method.label,
          ),
          PlancheKeyValue(
            label: 'Initié le',
            value: AccountDates.day(payment.createdAt),
          ),
          PlancheKeyValue(
            label: 'Confirmé le',
            value: confirmed == null ? '—' : AccountDates.day(confirmed),
          ),
          if (payment.status == OnlinePaymentStatus.failed && code != null)
            PlancheNote(
              text: PaymentFailure.message(code),
              icon: PlancheIcons.exclamationmarkCircle,
              tone: PlancheTone.danger,
            ),
          if (payment.cancellable)
            PlancheGhostButton(
              label: 'Annuler ce paiement',
              tone: PlancheGhostTone.danger,
              expanded: true,
              onPressed: () {
                close();
                onCancel();
              },
            ),
          if (payment.status == OnlinePaymentStatus.succeeded)
            PlancheButton(
              label: 'Voir la quittance',
              expanded: true,
              onPressed: () {
                close();
                onReceipt();
              },
            ),
          Align(
            child: PlancheTextButton(label: 'Fermer', onPressed: close),
          ),
        ],
      );
    },
  );
}
