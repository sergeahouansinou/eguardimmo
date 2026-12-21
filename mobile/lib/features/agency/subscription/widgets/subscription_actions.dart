import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../models/billing_subscription.dart';

class const SubscriptionActions({
  super.key,
  required final BillingSubscription subscription,
  required final bool busy,
  required final VoidCallback onPortal,
  required final VoidCallback onCancel,
  required final VoidCallback onResume,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final buttons = <Widget>[
      if (subscription.hasBillingAccount)
        AppButton(
          label: 'Moyen de paiement et facturation',
          style: AppButtonStyle.outline,
          expanded: true,
          loading: busy,
          onPressed: onPortal,
        ),
      if (subscription.canResume)
        AppButton(
          label: 'Reprendre l’abonnement',
          expanded: true,
          loading: busy,
          onPressed: onResume,
        ),
      if (subscription.canCancel)
        AppButton(
          label: 'Résilier en fin de période',
          style: AppButtonStyle.dangerOutline,
          expanded: true,
          loading: busy,
          onPressed: onCancel,
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: buttons,
      ),
    );
  }
}
