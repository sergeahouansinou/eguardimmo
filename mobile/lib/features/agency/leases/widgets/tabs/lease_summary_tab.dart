import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_labels.dart';
import '../../models/lease_regime.dart';

class const LeaseSummaryTab({super.key, required final Lease lease})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = lease.summary;
    final notice = lease.notice;
    final jurisdiction = [
      for (final entry in lease.jurisdictionData.entries)
        if (entry.value != null)
          KeyValueRow(
            label: JurisdictionField.labels[entry.key] ?? entry.key,
            value: LeaseLabels.value(entry.value),
          ),
    ];
    final custom = [
      for (final entry in lease.customFields.entries)
        KeyValueRow(label: entry.key, value: LeaseLabels.value(entry.value)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Bail'),
        RuledFacts(
          children: [
            KeyValueRow(
              label: 'Régime',
              value: LeaseLabels.regime(summary.regimeKey),
            ),
            KeyValueRow(
              label: 'Début',
              value: LeaseLabels.day(summary.startsOn),
            ),
            KeyValueRow(
              label: 'Fin',
              value: LeaseLabels.day(summary.endDate, empty: 'Sans terme fixé'),
            ),
            KeyValueRow(
              label: 'Durée',
              value: LeaseLabels.months(summary.durationMonths),
            ),
            KeyValueRow(
              label: 'Reconduction tacite',
              value: LeaseLabels.yesNo(summary.tacitRenewal),
            ),
            KeyValueRow(
              label: 'Signé le',
              value: LeaseLabels.day(lease.signedOn, empty: 'Pas encore signé'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        const SectionLabel(title: 'Échéance et paiement'),
        RuledFacts(
          children: [
            KeyValueRow(label: 'Périodicité', value: summary.periodicity.label),
            KeyValueRow(
              label: 'Échéance',
              value: LeaseLabels.dueDay(lease.dueDay),
            ),
            KeyValueRow(label: 'Terme', value: lease.billingTiming.label),
            KeyValueRow(
              label: 'Mode de paiement',
              value: lease.paymentMethod?.label ?? 'Non précisé',
            ),
          ],
        ),
        if (notice != null) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Préavis'),
          RuledFacts(
            children: [
              KeyValueRow(
                label: 'Reçu le',
                value: LeaseLabels.day(notice.receivedOn),
              ),
              KeyValueRow(
                label: 'Donné par',
                value: notice.givenBy?.label ?? 'Non précisé',
              ),
              KeyValueRow(
                label: 'Départ le',
                value: LeaseLabels.day(notice.lastDay, empty: 'Non fixé'),
              ),
              if (notice.reason case final reason?)
                KeyValueRow(label: 'Motif', value: reason),
            ],
          ),
        ],
        if (jurisdiction.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Conditions du régime'),
          RuledFacts(children: jurisdiction),
        ],
        if (custom.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Champs personnalisés'),
          RuledFacts(children: custom),
        ],
        if (lease.note case final note? when note.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Note'),
          Text(note, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ],
    );
  }
}
