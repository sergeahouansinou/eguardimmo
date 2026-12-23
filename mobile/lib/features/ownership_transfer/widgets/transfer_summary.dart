import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../models/ownership_transfer.dart';
import '../utils/transfer_labels.dart';
import 'transfer_outcome.dart';
import 'transfer_party_card.dart';

/// Corps de la maquette 35 : l'agence, l'ancien et le nouveau titulaire, le
/// détail du transfert, puis la note ou le résultat selon l'état.
class const TransferSummary({
  super.key,
  required final OwnershipTransfer transfer,
  required final DateTime now,
}) extends StatelessWidget {
  static const _statusBadge = <TransferStatus, (String, PlancheTone)>{
    TransferStatus.pending: ('En attente', PlancheTone.warning),
    TransferStatus.accepted: ('Accepté', PlancheTone.ok),
    TransferStatus.refused: ('Refusé', PlancheTone.danger),
    TransferStatus.cancelled: ('Annulé', PlancheTone.neutral),
    TransferStatus.expired: ('Expiré', PlancheTone.neutral),
  };

  @override
  Widget build(BuildContext context) {
    final recipient = transfer.viewer == TransferViewer.recipient;
    final (statusLabel, statusTone) = _statusBadge[transfer.status]!;
    final reason = transfer.reason;
    final refusal = transfer.refusalReason;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        TransferPartyCard(
          title: transfer.organizationName,
          badge: PlancheBadge(label: statusLabel, tone: statusTone),
        ),
        const PlancheSectionHeader(title: 'Propriétaire actuel'),
        TransferPartyCard(
          title: transfer.from.name,
          subtitle: transfer.from.email,
          initials: PlancheAvatar.initialsOf(transfer.from.name),
          mine: !recipient,
          badge: recipient
              ? const PlancheBadge(label: 'Titulaire')
              : const PlancheBadge(label: 'Vous', tone: PlancheTone.ok),
        ),
        const Center(
          child: ExcludeSemantics(
            child: Icon(
              PlancheIcons.arrowDown,
              size: 22,
              color: PlancheColors.muted,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(left: 2),
          child: Text(
            'Nouveau propriétaire',
            semanticsLabel: 'Nouveau propriétaire',
            style: PlancheText.section,
          ),
        ),
        TransferPartyCard(
          title: transfer.to.name,
          subtitle: transfer.to.email,
          initials: PlancheAvatar.initialsOf(transfer.to.name),
          mine: recipient,
          badge: recipient
              ? const PlancheBadge(label: 'Vous', tone: PlancheTone.ok)
              : const PlancheBadge(label: 'Destinataire'),
        ),
        PlancheCard(
          child: PlancheKeyValueList(
            rows: [
              PlancheKeyValue(
                label: 'Expire',
                value: TransferLabels.expiry(transfer, now: now),
              ),
              if (reason != null)
                PlancheKeyValue(label: 'Raison', value: reason),
              PlancheKeyValue(
                label: 'Initié le',
                value: TransferLabels.initiated(transfer.initiatedAt),
              ),
              if (refusal != null)
                PlancheKeyValue(label: 'Motif du refus', value: refusal),
            ],
          ),
        ),
        if (transfer.isPending)
          PlancheNote(
            icon: PlancheIcons.infoCircle,
            text: recipient
                ? 'En acceptant, vous devenez titulaire de l’agence : accès, abonnement et facturation passent sous votre responsabilité.'
                : '${transfer.to.name} doit confirmer avec son mot de passe avant l’échéance. Vous restez titulaire d’ici là.',
          )
        else
          TransferOutcome(transfer: transfer),
      ],
    );
  }
}
