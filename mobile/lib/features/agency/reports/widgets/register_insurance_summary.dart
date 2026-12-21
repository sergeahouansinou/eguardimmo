import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/refresh_failure_banner.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/register_insurance.dart';
import '../viewmodels/register_viewmodels.dart';

class const RegisterInsuranceSummaryStrip({
  super.key,
  required final RegisterInsuranceSummaryViewModel summary,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = summary.state;
    final data = state.dataOrNull;
    if (data == null) {
      return switch (state) {
        Failed<RegisterInsuranceSummary>(:final message) =>
          RefreshFailureBanner(
            message: 'Synthèse indisponible : $message',
            onRetry: summary.load,
          ),
        _ => const SizedBox.shrink(),
      };
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.md,
        AppSpacing.screenGutter,
        0,
      ),
      child: Semantics(
        container: true,
        label: 'Synthèse des assurances',
        child: Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.xs,
          children: [
            _Count('Baux suivis', data.total, PillTone.neutral),
            _Count('À jour', data.conforming, PillTone.success),
            _Count('Expirent bientôt', data.expiring, PillTone.warning),
            _Count('Manquantes', data.missing, PillTone.danger),
            _Count('Dépôts à traiter', data.pendingSubmissions, PillTone.info),
          ],
        ),
      ),
    );
  }
}

class const _Count(final String label, final int count, final PillTone tone)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$count ',
            style: theme.textTheme.labelLarge?.copyWith(
              color: tone.color(context.palette),
            ),
          ),
          TextSpan(
            text: label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
