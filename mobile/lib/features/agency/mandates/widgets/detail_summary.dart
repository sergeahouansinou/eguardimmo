import 'package:flutter/material.dart';

import '../../kit/kit_buttons.dart';
import '../../kit/kit_rows.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../display/mandate_labels.dart';
import '../models/mandate_detail.dart';
import '../models/mandate_end_request.dart';
import 'mandate_avatar.dart';
import 'mandate_icons.dart';

/// En-tête de la fiche : statut et référence, propriétaire, période, signature
/// et reconduction.
class const MandateSummary({
  super.key,
  required final MandateDetail detail,
  required final DateTime? endsOn,
  required final VoidCallback onOpenMandant,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final mandate = detail.summary;
    final name = mandate.mandant.displayName;
    final signed = detail.signedOn;
    final tacit = mandate.tacitRenewal
        ? '${detail.renewalMonths} mois · préavis ${detail.noticeMonths} mois'
        : 'Non · préavis ${detail.noticeMonths} mois';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            spacing: 8,
            children: [
              Text(
                MandateText.statusLabel(mandate),
                style: TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w600,
                  color: MandateText.statusColor(mandate),
                ),
              ),
              Flexible(
                child: Text(
                  mandate.reference,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KitText.sub,
                ),
              ),
            ],
          ),
        ),
        Semantics(
          button: true,
          label: 'Ouvrir la fiche de $name',
          excludeSemantics: true,
          child: InkWell(
            onTap: onOpenMandant,
            child: Row(
              spacing: 10,
              children: [
                MandateAvatar(initials: kitInitials(name)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: KitText.title),
                      const Text('Propriétaire · mandant', style: KitText.tiny),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        KitKeyValue(
          label: 'Période',
          value:
              '${MandateText.day(mandate.startsOn)} → ${MandateText.day(endsOn ?? mandate.endDate)}',
        ),
        KitKeyValue(
          label: 'Signé le',
          value: signed == null ? '—' : MandateText.day(signed),
        ),
        KitKeyValue(label: 'Reconduction tacite', value: tacit, last: true),
      ],
    );
  }
}

/// Demande de fin du propriétaire, avec ses deux issues.
class const EndRequestCard({
  super.key,
  required final MandateEndRequest request,
  required final bool canAct,
  required final bool busy,
  required final VoidCallback onDismiss,
  required final VoidCallback onEnd,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final reason = request.reason;
    final received = MandateText.day(request.requestedAt.toLocal());
    return KitCard(
      children: [
        Row(
          spacing: 6,
          children: [
            const Icon(MandateIcons.alert, size: 18, color: KitColors.night),
            Expanded(
              child: Semantics(
                header: true,
                child: const Text(
                  'Le propriétaire demande la fin du mandat',
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w700,
                    color: KitColors.night,
                  ),
                ),
              ),
            ),
          ],
        ),
        Text(
          reason == null || reason.isEmpty
              ? 'Reçue le $received'
              : 'Reçue le $received · « $reason »',
          style: KitText.sub,
        ),
        if (canAct)
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Center(
                  child: KitTextButton(
                    label: 'Classer sans suite',
                    onPressed: busy ? null : onDismiss,
                  ),
                ),
              ),
              Expanded(
                child: KitButton(
                  label: 'Mettre fin',
                  expanded: true,
                  onPressed: busy ? null : onEnd,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Mandat terminé : date de fin et motif.
class const EndedCard({
  super.key,
  required final MandateTermination termination,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final effective = termination.effectiveOn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 2),
          child: Row(
            spacing: 6,
            children: [
              Icon(MandateIcons.alert, size: 18, color: KitColors.error),
              Text(
                'Mandat terminé',
                style: TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w700,
                  color: KitColors.error,
                ),
              ),
            ],
          ),
        ),
        KitKeyValue(
          label: 'Prend fin le',
          value: effective == null ? '—' : MandateText.day(effective),
        ),
        KitKeyValue(label: 'Motif', value: termination.reason, last: true),
      ],
    );
  }
}
