import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/info_card.dart';
import '../../../../../../core/widgets/key_value_row.dart';
import '../../../../../../core/widgets/ruled_facts.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../money_route_names.dart';
import '../../widgets/banking_common.dart';
import '../models/online_payment.dart';

class const OnlinePaymentScreen({
  super.key,
  required final OnlinePayment payment,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fees = payment.fees;
    return SubPageScaffold(
      title: 'Règlement en ligne',
      fallbackRoute: MoneyRoutes.onlinePayments,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(
                  payment.tenantName ?? payment.leaseReference,
                  style: theme.textTheme.titleMedium,
                ),
                Text(payment.amount.text, style: theme.textTheme.headlineSmall),
                StatusPill(
                  label: payment.statusLabel,
                  tone: switch (payment.state) {
                    OnlineState.paid => PillTone.success,
                    OnlineState.processing => PillTone.info,
                    OnlineState.failed => PillTone.danger,
                    OnlineState.cancelled => PillTone.neutral,
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          RuledFacts(
            children: [
              KeyValueRow(label: 'Bail', value: payment.leaseReference),
              if (payment.place.isNotEmpty)
                KeyValueRow(label: 'Logement', value: payment.place),
              KeyValueRow(
                label: 'Moyen de paiement',
                value: payment.methodLabel,
              ),
              KeyValueRow(
                label: 'Demandé le',
                value: dayText(payment.createdAt.toLocal()),
              ),
              if (payment.confirmedAt case final at?)
                KeyValueRow(label: 'Confirmé le', value: dayText(at.toLocal())),
              if (fees != null) ...[
                KeyValueRow(
                  label: 'Frais du prestataire',
                  value: fees.provider.text,
                ),
                KeyValueRow(
                  label: 'Frais de service',
                  value: fees.application.text,
                ),
                KeyValueRow(label: 'Frais au total', value: fees.total.text),
              ],
              if (payment.net case final net?)
                KeyValueRow(
                  label: 'Net reçu',
                  value: net.text,
                  emphasized: true,
                ),
              if (payment.failureCode case final code?)
                KeyValueRow(
                  label: 'Motif de l’échec',
                  value: code,
                  tone: PillTone.danger,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
