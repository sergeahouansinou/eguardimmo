import 'package:flutter/material.dart';

import '../../../../../core/state/load_state.dart';
import '../../../kit/kit_sections.dart';
import '../../models/lease_action_args.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_follow_up.dart';
import 'lease_detail_atoms.dart';

class const _Entry({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
}) {}

/// Actions du bail absentes de la planche (signature, avenant, parties, lots,
/// pièces, préavis…) : lignes de registre sous « Gestion du bail », selon
/// l'état du bail ; réservées à l'équipe.
List<Widget> leaseManagementSection(
  Lease lease, {
  required bool team,
  required LoadState<LeaseFollowUp> followUp,
  required void Function(
    LeaseActionKind kind, {
    String? targetId,
    String? noticeRequestId,
  })
  onAction,
  required VoidCallback onEdit,
  required VoidCallback onRemind,
}) {
  if (!team) return const [];
  final entries = <_Entry>[];
  void action(
    IconData icon,
    String label,
    LeaseActionKind kind, {
    String? targetId,
    String? noticeRequestId,
  }) => entries.add(
    _Entry(
      icon: icon,
      label: label,
      onTap: () =>
          onAction(kind, targetId: targetId, noticeRequestId: noticeRequestId),
    ),
  );

  if (lease.canEditLight) {
    entries.add(
      _Entry(icon: LeaseIcons.pencil, label: 'Modifier le bail', onTap: onEdit),
    );
  }
  if (lease.canSign) {
    action(LeaseIcons.signed, 'Signer le bail', LeaseActionKind.sign);
  }
  if (lease.canOperate) {
    action(LeaseIcons.pencil, 'Réviser le loyer', LeaseActionKind.revision);
    action(LeaseIcons.pencil, 'Avenant au bail', LeaseActionKind.amendment);
    action(
      LeaseIcons.pencil,
      'Corriger un montant',
      LeaseActionKind.correction,
    );
    action(LeaseIcons.notice, 'Enregistrer un préavis', LeaseActionKind.notice);
  }
  if (lease.canEditLight) {
    action(LeaseIcons.add, 'Ajouter une partie', LeaseActionKind.addParty);
    for (final line in lease.parties) {
      if (!line.isOpen) continue;
      action(
        LeaseIcons.end,
        'Mettre fin : ${line.party.label} (${line.role.label.toLowerCase()})',
        LeaseActionKind.endParty,
        targetId: line.id,
      );
    }
    action(LeaseIcons.add, 'Ajouter un lot', LeaseActionKind.addUnit);
    for (final line in lease.units) {
      if (!line.isOpen) continue;
      action(
        LeaseIcons.end,
        'Retirer le lot ${line.unit.label}',
        LeaseActionKind.endUnit,
        targetId: line.id,
      );
    }
  }
  if (lease.canDocuments) {
    action(
      LeaseIcons.documents,
      'Partager une pièce',
      LeaseActionKind.shareDocument,
    );
    entries.add(
      _Entry(
        icon: LeaseIcons.insurance,
        label: 'Relancer l’assurance',
        onTap: onRemind,
      ),
    );
  }
  final notices = followUp.dataOrNull?.notices ?? const <NoticeRequest>[];
  final names = {
    for (final line in lease.parties) line.party.id: line.party.label,
  };
  for (final request in notices) {
    final who = names[request.partyId] ?? 'un locataire';
    if (request.canAcknowledge) {
      action(
        LeaseIcons.notice,
        'Accuser réception du congé de $who',
        LeaseActionKind.acknowledgeNotice,
        targetId: request.id,
      );
    }
    if (request.canRecord && lease.canOperate) {
      action(
        LeaseIcons.notice,
        'Enregistrer le préavis de $who',
        LeaseActionKind.notice,
        noticeRequestId: request.id,
      );
    }
  }
  if (lease.canDuplicate) {
    action(LeaseIcons.renew, 'Dupliquer le bail', LeaseActionKind.duplicate);
  }
  if (lease.canCancel) {
    action(LeaseIcons.end, 'Annuler le brouillon', LeaseActionKind.cancel);
  }
  if (lease.canArchive) {
    action(LeaseIcons.end, 'Archiver le bail', LeaseActionKind.archive);
  }
  if (lease.canRestore) {
    action(LeaseIcons.renew, 'Restaurer le bail', LeaseActionKind.restore);
  }
  if (entries.isEmpty) return const [];
  return [
    const LeaseSectionTitle('Gestion du bail'),
    KitRegister(
      children: [
        for (final entry in entries)
          LeaseLinkRow(
            icon: entry.icon,
            label: entry.label,
            onTap: entry.onTap,
          ),
      ],
    ),
  ];
}
