import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_controls.dart';
import '../../../kit/kit_rows.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../detail/lease_detail_atoms.dart';
import '../detail/lease_detail_context.dart';
import '../detail/lease_detail_texts.dart';

/// Onglet Contrat : reconduction tacite, dates clés et conditions.
List<Widget> leaseContractTab(
  LeaseDetailContext c, {
  required ValueChanged<bool>? onTacit,
}) {
  final lease = c.lease;
  final summary = lease.summary;
  final deadline = LeaseDetailTexts.tenantNoticeDeadline(lease);
  final revision = c.tenancy?.nextRevisionOn;
  final tense = lease.jurisdictionData['tense_zone'];
  final tacit = summary.tacitRenewal;
  return [
    Row(
      spacing: 10,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Reconduction tacite',
                style: TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w600,
                  color: KitColors.text,
                ),
              ),
              Text(
                tacit
                    ? 'Le bail sera reconduit automatiquement à son échéance, sauf congé.'
                    : 'Le bail ne sera pas reconduit automatiquement à son échéance.',
                style: KitText.tiny,
              ),
            ],
          ),
        ),
        KitSwitch(
          value: tacit,
          onChanged: onTacit,
          label: 'Reconduction tacite',
        ),
      ],
    ),
    const LeaseSectionTitle('Dates clés'),
    KitRegister(
      children: [
        LeaseKeyRow(
          label: 'Période du bail',
          value: LeaseDetailTexts.period(lease),
        ),
        LeaseKeyRow(label: 'Durée', value: '${summary.durationMonths} mois'),
        if (deadline != null)
          LeaseKeyRow(
            label: 'Préavis locataire au plus tard le',
            value: Formatters.dateLong(deadline),
          ),
        if (revision != null)
          LeaseKeyRow(
            label: lease.jurisdictionData['revision_index'] == 'irl'
                ? 'Prochaine révision (IRL)'
                : 'Prochaine révision',
            value: Formatters.dateLong(revision),
            valueColor: KitColors.night,
            badge: LeaseDetailTexts.revisionIn(c.today, revision),
            badgeTone: KitTone.warning,
          ),
      ],
    ),
    const LeaseSectionTitle('Conditions'),
    KitRegister(
      children: [
        LeaseKeyRow(
          label: 'Régime',
          value: LeaseDetailTexts.regime(summary.regimeKey),
        ),
        LeaseKeyRow(
          label: 'Échéance',
          value: LeaseDetailTexts.dueDay(lease.dueDay, summary.periodicity),
        ),
        LeaseKeyRow(label: 'Périodicité', value: summary.periodicity.label),
        LeaseKeyRow(
          label: 'Facturation',
          value: LeaseDetailTexts.billing(lease.billingTiming),
        ),
        if (lease.paymentMethod case final method?)
          LeaseKeyRow(label: 'Mode de paiement', value: method.label),
        if (tense is bool)
          LeaseKeyRow(
            label: 'Zone tendue',
            value: tense ? 'Oui' : 'Non',
            badge: tense ? 'Préavis 1 mois' : null,
            badgeTone: KitTone.info,
          ),
      ],
    ),
  ];
}
