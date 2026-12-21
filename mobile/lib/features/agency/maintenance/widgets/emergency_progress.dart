import 'package:flutter/material.dart';

import '../../../../core/services/phone_launcher.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/emergency_draft.dart';
import '../viewmodels/emergency_viewmodel.dart';

class const EmergencyProgress({
  super.key,
  required final EmergencyViewModel model,
  required final EmergencyDraft draft,
  required final VoidCallback onOpen,
  required final VoidCallback onBack,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final contact = model.result?.supplierContact;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        Text(
          model.completed
              ? 'Urgence engagée'
              : model.failure == null
              ? 'Engagement en cours…'
              : 'Engagement interrompu',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.md),
        for (final step in EmergencyStep.values)
          if (step != EmergencyStep.assign || draft.supplier != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Icon(
                    switch (model.statusOf(step)) {
                      StepStatus.done => Icons.check_circle_rounded,
                      StepStatus.failed => Icons.error_rounded,
                      StepStatus.running => Icons.sync_rounded,
                      StepStatus.waiting => Icons.radio_button_unchecked,
                    },
                    size: AppSpacing.icon,
                    color: switch (model.statusOf(step)) {
                      StepStatus.done => p.onSuccessSoft,
                      StepStatus.failed => p.onDangerSoft,
                      _ => p.textMuted,
                    },
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(step.label)),
                ],
              ),
            ),
        if (model.failure case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Reprendre là où ça s’est arrêté',
            expanded: true,
            loading: model.running,
            onPressed: () => model.run(draft),
          ),
        ],
        if (model.completed) ...[
          const SizedBox(height: AppSpacing.md),
          const InlineMessage(
            message:
                'Les travaux sont engagés sans attendre l’accord du propriétaire. '
                'Prévenez le prestataire maintenant.',
            tone: PillTone.warning,
          ),
          const SizedBox(height: AppSpacing.md),
          if (contact?.phone case final phone?) ...[
            AppButton(
              label: 'Appeler ${contact!.name}',
              expanded: true,
              onPressed: () =>
                  _launch(context, () => const PhoneLauncher().call(phone)),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Envoyer un SMS',
              style: AppButtonStyle.outline,
              expanded: true,
              onPressed: () =>
                  _launch(context, () => const PhoneLauncher().message(phone)),
            ),
            const SizedBox(height: AppSpacing.sm),
          ] else if (draft.supplier != null)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.sm),
              child: InlineMessage(
                message: 'Aucun numéro enregistré pour ce prestataire : ouvrez sa fiche pour le joindre.',
                tone: PillTone.info,
              ),
            ),
          AppButton(
            label: 'Ouvrir la fiche de l’intervention',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: onOpen,
          ),
        ],
        if (!model.completed && !model.running && model.failure == null)
          AppButton(
            label: 'Retour',
            style: AppButtonStyle.ghost,
            onPressed: onBack,
          ),
      ],
    );
  }

  static Future<void> _launch(
    BuildContext context,
    Future<bool> Function() action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await action();
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Impossible d’ouvrir l’application d’appel.'),
        ),
      );
    }
  }
}
