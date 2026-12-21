import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../models/agency_intervention.dart';
import '../models/intervention_detail.dart';
import 'intervention_flows.dart';

const _editable = {
  InterventionStatus.reported,
  InterventionStatus.qualified,
  InterventionStatus.quoting,
  InterventionStatus.awaitingApproval,
  InterventionStatus.approved,
  InterventionStatus.scheduled,
  InterventionStatus.inProgress,
};

/// Actions proposées selon le statut lu sur le serveur ; le serveur reste
/// l'autorité et refuse (409) toute transition qui ne convient plus. La
/// première est l'action principale, les autres passent à la ligne.
class const InterventionActionButtons({
  super.key,
  required final InterventionDetail detail,
  required final InterventionFlows flows,
  required final bool disabled,
  required final VoidCallback onEdit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final status = detail.status;
    Widget action(
      String label,
      VoidCallback onPressed, {
      AppButtonStyle style = AppButtonStyle.ghost,
    }) => AppButton(
      label: label,
      style: style,
      loading: disabled,
      onPressed: onPressed,
    );

    final primary = <Widget>[
      if (status == InterventionStatus.reported)
        action(
          'Qualifier',
          () => flows.qualify(context, detail),
          style: AppButtonStyle.primary,
        ),
      if (status == InterventionStatus.qualified ||
          status == InterventionStatus.quoting)
        action(
          'Assigner un prestataire',
          () => flows.assign(context),
          style: AppButtonStyle.primary,
        ),
      if (status == InterventionStatus.inProgress)
        action(
          'Terminer l’intervention',
          () => flows.complete(context, detail),
          style: AppButtonStyle.primary,
        ),
      if (status == InterventionStatus.completed ||
          status == InterventionStatus.invoiced)
        action(
          'Clôturer l’intervention',
          () => flows.close(context, detail),
          style: AppButtonStyle.primary,
        ),
    ];
    final secondary = <Widget>[
      if (status == InterventionStatus.qualified ||
          status == InterventionStatus.quoting)
        action('Engager les travaux', () => flows.engage(context, detail)),
      if (_editable.contains(status)) action('Modifier', onEdit),
      if (status == InterventionStatus.completed && !detail.hasLiveInvoice)
        action('Rouvrir l’intervention', () => flows.reopen(context)),
      if (status == InterventionStatus.reported ||
          status == InterventionStatus.qualified)
        action('Refuser la demande', () => flows.decline(context)),
      if (_editable.contains(status))
        action(
          'Annuler l’intervention',
          () => flows.cancel(context),
          style: AppButtonStyle.dangerOutline,
        ),
    ];
    if (primary.isEmpty && secondary.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final button in primary) ...[
            SizedBox(width: double.infinity, child: button),
            const SizedBox(height: AppSpacing.sm),
          ],
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: secondary,
          ),
        ],
      ),
    );
  }
}
