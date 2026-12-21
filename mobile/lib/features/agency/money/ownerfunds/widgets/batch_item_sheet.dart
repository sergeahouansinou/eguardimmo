import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/owner_funds_enums.dart';
import '../models/payout_batch.dart';
import 'owner_funds_parts.dart';

enum ItemAction() {
  include,
  exclude,
  execute,
  fail,
  returned,
}

/// Fiche d'un reversement du lot : état, montants et actions permises par
/// l'état du lot et par les droits du rôle. Le serveur reste juge.
class const BatchItemSheet({
  super.key,
  required final PayoutItem item,
  required final String name,
  required final BatchStatus batchStatus,
  required final bool canPrepare,
  required final bool canSensitive,
}) extends StatelessWidget {
  List<(ItemAction, String, bool)> get _actions => [
    if (canPrepare && batchStatus == BatchStatus.draft && item.canToggle)
      item.isIncluded
          ? (ItemAction.exclude, 'Exclure du lot', false)
          : (ItemAction.include, 'Inclure dans le lot', false),
    if (canSensitive &&
        batchStatus == BatchStatus.validated &&
        item.isPending) ...[
      (ItemAction.execute, 'Déclarer le virement exécuté', false),
      (ItemAction.fail, 'Déclarer un échec de virement', true),
    ],
    if (canSensitive && item.canReturn)
      (ItemAction.returned, 'Déclarer un retour bancaire', true),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actions = _actions;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(name, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: StatusPill(label: item.status.label, tone: item.status.tone),
        ),
        KeyValueRow(
          label: 'Net à reverser',
          value: item.net.text,
          emphasized: true,
        ),
        KeyValueRow(label: 'Honoraires réglés', value: item.feesSettled.text),
        KeyValueRow(label: 'Compte', value: last4Text(item.bankLast4)),
        if (item.exclusionReason case final reason?)
          KeyValueRow(label: 'Motif d’exclusion', value: reason.label),
        if (item.executedOn != null)
          KeyValueRow(label: 'Exécuté le', value: dayText(item.executedOn)),
        if (item.bankReference case final reference?)
          KeyValueRow(label: 'Référence bancaire', value: reference),
        if (item.failureReason case final reason?)
          KeyValueRow(label: 'Motif', value: reason),
        if (item.executedSolo)
          const KeyValueRow(
            label: 'Contrôle',
            value: 'Exécuté sans second validateur',
            tone: PillTone.warning,
          ),
        const SizedBox(height: AppSpacing.md),
        if (actions.isEmpty)
          const ReadOnlyNotice()
        else
          for (final (action, label, danger) in actions) ...[
            AppButton(
              label: label,
              expanded: true,
              style: danger
                  ? AppButtonStyle.dangerOutline
                  : AppButtonStyle.outline,
              onPressed: () => Navigator.of(context).pop(action),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}
