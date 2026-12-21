import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/form_references.dart';

class const UnitField({
  super.key,
  required final UnitOption? unit,
  required final VoidCallback onPick,
  final InterventionContext? context,
  final bool loading = false,
  final String? failure,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext buildContext) {
    final theme = Theme.of(buildContext);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: buildContext.palette.textMuted,
    );
    final info = context;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Lot concerné', style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: unit == null ? 'Choisir un lot' : unit!.title,
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: onPick,
        ),
        if (error case final message?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        if (loading)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.sm),
            child: LinearProgressIndicator(),
          ),
        if (failure case final message?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: InlineMessage(message: message),
          ),
        if (info != null) ...[
          const SizedBox(height: AppSpacing.sm),
          if (info.mandateSuspended)
            const InlineMessage(
              message: 'Le mandat de ce lot est suspendu : seule une urgence peut être engagée.',
              tone: PillTone.warning,
            ),
          if (info.mandantName case final name?)
            Text('Propriétaire : $name', style: muted),
          if (info.worksLimit case final limit?)
            Text('Plafond travaux du mandat : ${limit.text}', style: muted),
          if (info.tenants.isNotEmpty)
            Text(
              'Locataire${info.tenants.length > 1 ? 's' : ''} : '
              '${info.tenants.map((t) => t.name).join(', ')}',
              style: muted,
            ),
        ],
      ],
    );
  }
}
