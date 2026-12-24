import 'package:flutter/material.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/state/load_state.dart';
import '../../../kit/kit_sections.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';
import '../../models/lease_follow_up.dart';
import '../detail/lease_detail_atoms.dart';
import '../detail/lease_detail_context.dart';
import '../detail/lease_file_openers.dart';
import '../detail/lease_insurance_block.dart';

const _attestations = [
  (0, 'Attestation de résidence'),
  (1, 'Attestation de loyer à jour'),
  (2, 'Situation locative'),
];

const _exitAttestations = [
  (3, 'Fin de bail'),
  (4, 'Remise des clés'),
  (5, 'Restitution du dépôt'),
];

bool _exited(Lease lease) =>
    lease.phase == LeasePhase.ended || lease.status == LeaseStatus.terminated;

/// Onglet Documents : contrat, pièces partagées, attestations et assurance.
List<Widget> leaseDocumentsTab(
  BuildContext context,
  LeaseDetailContext c, {
  required String organization,
  required LoadState<LeaseFollowUp> followUp,
  required bool busy,
  required VoidCallback onRetryFollowUp,
  required void Function(InsuranceSubmission submission) onAccept,
  required void Function(InsuranceSubmission submission) onReject,
}) {
  final lease = c.lease;
  Future<void> attestation(int tab) => c.open(
    RouteName.agencyLeaseAttestation,
    arguments: ResourceArgs(lease.id, tab: tab),
  );
  return [
    const LeaseSectionTitle('Documents'),
    KitRegister(
      children: [
        if (lease.signedFileId != null)
          LeaseLinkRow(
            icon: LeaseIcons.contract,
            label: 'Contrat de bail signé',
            trailing: LeaseIcons.download,
            onTap: () => openSignedLease(
              context,
              organization: organization,
              lease: lease,
            ),
          ),
        LeaseLinkRow(
          icon: LeaseIcons.download,
          label: 'Télécharger le contrat',
          trailing: LeaseIcons.download,
          onTap: () => openLeaseContract(
            context,
            organization: organization,
            lease: lease,
          ),
        ),
        LeaseLinkRow(
          icon: LeaseIcons.documents,
          label: 'Documents partagés avec le locataire',
          onTap: () => c.open(RouteName.agencyDocumentsHome),
        ),
      ],
    ),
    const LeaseSectionTitle('Attestations'),
    KitRegister(
      children: [
        for (final (tab, label) in _attestations)
          LeaseLinkRow(
            icon: LeaseIcons.signed,
            label: label,
            onTap: () => attestation(tab),
          ),
        for (final (tab, label) in _exitAttestations)
          if (_exited(lease))
            LeaseLinkRow(
              icon: LeaseIcons.signed,
              label: label,
              onTap: () => attestation(tab),
            )
          else
            LeaseDisabledRow(
              icon: LeaseIcons.signed,
              label: label,
              reason: 'Disponible après la sortie',
            ),
      ],
    ),
    LeaseInsuranceBlock(
      lease: lease,
      state: followUp,
      canWrite: c.team,
      busy: busy,
      onRetry: onRetryFollowUp,
      onAccept: onAccept,
      onReject: onReject,
      onView: (submission) => openInsuranceProof(
        context,
        organization: organization,
        submission: submission,
      ),
    ),
  ];
}
