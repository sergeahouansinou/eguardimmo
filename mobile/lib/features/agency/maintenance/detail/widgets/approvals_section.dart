import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../models/intervention_detail.dart';
import '../../../models/intervention_parts.dart';
import 'detail_widgets.dart';

/// Accords du propriétaire : la décision reçue hors application est
/// enregistrée avec sa pièce écrite, ou la demande est retirée.
class const ApprovalsSection({
  super.key,
  required final InterventionDetail detail,
  required final bool canAct,
  required final void Function(InterventionApproval approval) onRecord,
  required final void Function(InterventionApproval approval) onWithdraw,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (detail.approvals.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return DetailSection(
      title: 'Accords du propriétaire',
      rows: [
        for (final approval in detail.approvals)
          DetailRow(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                TitleAmount(
                  title: approval.status.label,
                  amount: approval.amount.text,
                ),
                StatusPill(
                  label: approval.status.isOpen
                      ? 'À décider avant le ${Formatters.dateLong(approval.decideBefore.toLocal())}'
                      : 'Décision du ${Formatters.dateLong((approval.decidedAt ?? approval.decideBefore).toLocal())}',
                  tone: approval.status.isOpen
                      ? PillTone.warning
                      : PillTone.neutral,
                ),
                if (approval.comment case final comment?)
                  Text(comment, style: theme.textTheme.bodyMedium),
                if (canAct && approval.status.isOpen)
                  RowActions(
                    children: [
                      AppButton(
                        label: 'Enregistrer la décision',
                        style: AppButtonStyle.ghost,
                        onPressed: () => onRecord(approval),
                      ),
                      AppButton(
                        label: 'Retirer la demande d’accord',
                        style: AppButtonStyle.ghost,
                        onPressed: () => onWithdraw(approval),
                      ),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
