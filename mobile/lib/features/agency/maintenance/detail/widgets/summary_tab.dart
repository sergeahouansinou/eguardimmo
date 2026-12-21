import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../models/agency_intervention.dart';
import '../../../models/intervention_detail.dart';
import '../../../widgets/agency_cards.dart';
import 'contact_buttons.dart';
import 'detail_widgets.dart';

const _basisLabels = {
  'under_ceiling': 'Sous le plafond du mandat',
  'owner_approved': 'Accord du propriétaire',
  'emergency': 'Urgence',
  'self_managed': 'Gestion directe',
};

class const SummaryHeader({super.key, required final InterventionDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusPill(
              label: detail.status.label,
              tone: interventionTone(detail.status),
            ),
            if (detail.priority == InterventionPriority.urgent)
              const StatusPill(label: 'Urgente', tone: PillTone.danger),
            if (detail.priority == InterventionPriority.low)
              const StatusPill(label: 'Basse'),
            Text(detail.summary.reference, style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(detail.summary.title, style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        Text(detail.description, style: theme.textTheme.bodyLarge),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class const SummaryFacts({super.key, required final InterventionDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = detail.summary;
    final place = detail.place;
    final rows = <Widget>[
      KeyValueRow(label: 'Lot', value: summary.unitLabel),
      if (place != null)
        KeyValueRow(label: 'Adresse', value: place.address.oneLine),
      if (detail.room case final room?)
        KeyValueRow(label: 'Pièce', value: room),
      if (detail.availability case final availability?)
        KeyValueRow(label: 'Disponibilités', value: availability),
      if (summary.mandantName case final mandant?)
        KeyValueRow(
          label: 'Mandat',
          value: detail.mandateReference == null
              ? mandant
              : '$mandant · ${detail.mandateReference}',
        ),
      if (detail.tenants.isNotEmpty)
        KeyValueRow(
          label: detail.tenants.length > 1 ? 'Locataires' : 'Locataire',
          value: detail.tenants.map((t) => t.name).join(', '),
        ),
      KeyValueRow(
        label: 'Signalée le',
        value: Formatters.dateLong(summary.reportedOn),
      ),
      if (detail.reporterName case final name?)
        KeyValueRow(label: 'Signalée par', value: name),
      KeyValueRow(label: 'Responsabilité', value: detail.responsibility.label),
      if (detail.dueOn case final due?)
        KeyValueRow(label: 'Échéance', value: Formatters.dateLong(due)),
      if (summary.estimatedAmount case final amount?)
        KeyValueRow(label: 'Estimation', value: amount.text),
      if (detail.ceiling case final ceiling?)
        KeyValueRow(label: 'Plafond sans accord', value: ceiling.text),
      if (!detail.committed.isZero)
        KeyValueRow(label: 'Montant engagé', value: detail.committed.text),
      if (detail.approvalBasis case final basis?)
        KeyValueRow(
          label: 'Base d’accord',
          value: _basisLabels[basis] ?? basis,
        ),
      if (detail.emergencyReason case final reason?)
        KeyValueRow(label: 'Motif d’urgence', value: reason),
      if (detail.completedOn case final done?)
        KeyValueRow(label: 'Terminée le', value: Formatters.dateLong(done)),
      if (detail.completionNote case final note?)
        KeyValueRow(label: 'Note de fin de travaux', value: note),
      if (detail.closedAt case final closed?)
        KeyValueRow(
          label: 'Clôturée le',
          value: Formatters.dateLong(closed.toLocal()),
        ),
      if (detail.declineNote case final note?)
        KeyValueRow(label: 'Motif du refus', value: note),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Informations'),
        RuledFacts(children: rows),
        const SizedBox(height: AppSpacing.section),
        if (summary.supplierName case final supplier?) ...[
          const SectionLabel(title: 'Prestataire'),
          RuledGroup(
            children: [
              DetailRow(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      detail.supplierContact?.name ?? supplier,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    if (detail.supplierContact case final contact?) ...[
                      if (contact.phone case final phone?) MutedText(phone),
                      if (contact.email case final email?) MutedText(email),
                      ContactButtons(
                        phone: contact.phone,
                        email: contact.email,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.section),
        ],
      ],
    );
  }
}
