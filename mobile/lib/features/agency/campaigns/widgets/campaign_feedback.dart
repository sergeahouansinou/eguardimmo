import 'package:flutter/material.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../models/campaign_codes.dart';

Future<bool> runCampaignWrite<T extends Object>(
  BuildContext context,
  Future<T> Function() action, {
  required String Function(Object? value) success,
  bool reauth = false,
}) async {
  final outcome = await guardedWrite<T>(context, action, reauth: reauth);
  if (!context.mounted) return false;
  switch (outcome) {
    case GuardedDone(:final value):
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(success(value))));
      return true;
    case GuardedCancelled():
      return false;
    case GuardedRefused():
      await showCampaignRefusal(context, outcome);
      return false;
  }
}

Future<void> showCampaignRefusal(
  BuildContext context,
  GuardedRefused refusal,
) async {
  final isForbidden = refusal.status == 403;
  if (isForbidden && refusal.code == CampaignCodes.twoFactorRequired) {
    final navigator = Navigator.of(context);
    final activate = await showAppSheet<bool>(
      context,
      builder: (_) => const _NoticeSheet(
        title: 'Double authentification requise',
        message: CampaignCodes.twoFactorRequiredMessage,
        actionLabel: 'Activer la double authentification',
      ),
    );
    if (activate ?? false) {
      await navigator.pushNamed<Object?>(RouteName.accountTwoFactor);
    }
    return;
  }
  if (isForbidden && refusal.code == CampaignCodes.featureNotInPlan) {
    await showAppSheet<bool>(
      context,
      builder: (_) => const _NoticeSheet(
        title: 'Diffusions non incluses',
        message: CampaignCodes.featureNotInPlanMessage,
      ),
    );
    return;
  }
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(refusal.message)));
}

class const _NoticeSheet({
  required final String title,
  required final String message,
  final String? actionLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (actionLabel case final label?) ...[
            AppButton(
              label: label,
              expanded: true,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          AppButton(
            label: actionLabel == null ? 'Compris' : 'Plus tard',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}
