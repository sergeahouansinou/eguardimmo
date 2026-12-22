import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../models/payment_history.dart';
import '../../utils/account_dates.dart';
import 'payment_status_style.dart';

/// Ligne `.pr` de l'historique des paiements : icône de statut, titre, lieu,
/// moyen et date, puis montant et statut.
class const PaymentRow({
  super.key,
  required final PaymentEntry entry,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final payment = entry.payment;
    return PlancheTappable(
      onTap: onTap,
      fill: true,
      minHeight: 0,
      focusRadius: 0,
      semanticLabel: 'Détail du paiement ${entry.title}',
      builder: (context, pressed) => ColoredBox(
        color: pressed ? PlancheColors.pressed : Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              PlancheIconTile(
                icon: payment.status.icon,
                tone: payment.status.tone,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t1.copyWith(
                        fontSize: 13,
                        height: 18 / 13,
                      ),
                    ),
                    Text(
                      entry.place,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t3,
                    ),
                    Text(
                      '${payment.method.label} · ${AccountDates.day(payment.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t3,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 4,
                children: [
                  Text(
                    payment.amount.text,
                    style: PlancheText.t1.copyWith(
                      fontSize: 13,
                      height: 18 / 13,
                    ),
                  ),
                  PlancheBadge(
                    label: payment.status.shortLabel,
                    tone: payment.status.tone,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
