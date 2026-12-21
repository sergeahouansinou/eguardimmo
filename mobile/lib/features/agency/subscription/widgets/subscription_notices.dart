import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';

class const SubscriptionNotices({
  super.key,
  required final String? failure,
  required final bool needsTwoFactor,
  required final bool awaitingPayment,
  required final bool refreshing,
  required final VoidCallback onEnableTwoFactor,
  required final VoidCallback onRefresh,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final failure = this.failure;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (failure != null) InlineMessage(message: failure),
        if (needsTwoFactor)
          AppButton(
            label: 'Activer la double authentification',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: onEnableTwoFactor,
          ),
        if (awaitingPayment) ...[
          const InlineMessage(
            tone: PillTone.info,
            message:
                'En attente de confirmation du paiement. La formule change '
                'dès que le paiement est confirmé.',
          ),
          AppButton(
            label: 'Actualiser',
            style: AppButtonStyle.outline,
            expanded: true,
            loading: refreshing,
            onPressed: onRefresh,
          ),
        ],
      ],
    );
  }
}
