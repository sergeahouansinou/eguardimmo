import 'package:flutter/material.dart';

import '../../../../../core/state/load_state.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/skeleton.dart';
import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_rows.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';
import '../../models/lease_follow_up.dart';
import 'lease_detail_atoms.dart';
import 'lease_detail_texts.dart';

/// Justificatif d'assurance habitation le plus utile à traiter : celui à
/// valider d'abord, sinon le plus récent qui n'a pas été retiré.
InsuranceSubmission? leaseInsuranceFocus(InsuranceOverview overview) {
  final active = [
    for (final s in overview.submissions)
      if (s.status != InsuranceStatus.withdrawn) s,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return active.where((s) => s.isPending).firstOrNull ?? active.firstOrNull;
}

/// Bloc « Assurance habitation » de l'onglet Documents.
class const LeaseInsuranceBlock({
  super.key,
  required final Lease lease,
  required final LoadState<LeaseFollowUp> state,
  required final bool canWrite,
  required final bool busy,
  required final VoidCallback onRetry,
  required final void Function(InsuranceSubmission submission) onAccept,
  required final void Function(InsuranceSubmission submission) onReject,
  required final void Function(InsuranceSubmission submission) onView,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final data = state.dataOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const KitSection(title: 'Assurance habitation'),
        if (data == null)
          switch (state) {
            Failed<LeaseFollowUp>(:final message) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: KitText.error),
                KitTextButton(label: 'Réessayer', onPressed: onRetry),
              ],
            ),
            _ => const Skeleton(kind: SkeletonKind.compact, rows: 1),
          }
        else
          _Card(
            lease: lease,
            submission: leaseInsuranceFocus(data.insurance),
            coverage: data.insurance.coverage,
            canWrite: canWrite,
            busy: busy,
            onAccept: onAccept,
            onReject: onReject,
            onView: onView,
          ),
      ],
    );
  }
}

class const _Card({
  required final Lease lease,
  required final InsuranceSubmission? submission,
  required final CoverageState coverage,
  required final bool canWrite,
  required final bool busy,
  required final void Function(InsuranceSubmission submission) onAccept,
  required final void Function(InsuranceSubmission submission) onReject,
  required final void Function(InsuranceSubmission submission) onView,
}) extends StatelessWidget {
  String _title(InsuranceSubmission? s) {
    final tenants = lease.openTenants;
    if (s == null || tenants.length < 2) return 'Justificatif du locataire';
    final owner = tenants.where((t) => t.party.id == s.partyId).firstOrNull;
    return owner == null
        ? 'Justificatif du locataire'
        : 'Justificatif de ${owner.party.label}';
  }

  (String, KitTone?, String) _text(InsuranceSubmission? s) {
    if (s == null) {
      return ('Aucun justificatif déposé · ${coverage.label}', null, '');
    }
    final until = 'valable jusqu’au ${Formatters.dateLong(s.endsOn)}';
    return switch (s.status) {
      InsuranceStatus.pending => (
        'Déposé par le locataire le ${Formatters.dateLong(s.createdAt)} · $until',
        KitTone.warning,
        'À valider',
      ),
      InsuranceStatus.accepted => (
        s.decidedAt == null
            ? 'Validée · $until'
            : 'Validée le ${Formatters.dateLong(s.decidedAt!)} · $until',
        KitTone.ok,
        'Acceptée',
      ),
      InsuranceStatus.rejected => (
        'Motif : ${s.rejectionReason == null ? 'non précisé' : LeaseDetailTexts.rejectionLabel(s.rejectionReason!)} · le locataire est invité à redéposer',
        KitTone.danger,
        'Refusée',
      ),
      InsuranceStatus.withdrawn => (
        'Retiré par le locataire',
        KitTone.neutral,
        'Retirée',
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = submission;
    final (sub, tone, label) = _text(s);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 10,
          children: [
            const SizedBox.square(
              dimension: 24,
              child: Center(
                child: Icon(
                  LeaseIcons.insurance,
                  size: 18,
                  color: KitColors.accentDark,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _title(s),
                    style: const TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w600,
                      color: KitColors.text,
                    ),
                  ),
                  Text(sub, style: KitText.tiny),
                ],
              ),
            ),
            if (tone != null) LeaseBadge(label, tone: tone),
          ],
        ),
        if (s != null && canWrite && s.isPending)
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: LeaseOutlineButton(
                  label: 'Refuser',
                  onPressed: busy ? null : () => onReject(s),
                ),
              ),
              Expanded(
                child: KitButton(
                  label: 'Accepter',
                  busy: busy,
                  onPressed: () => onAccept(s),
                ),
              ),
            ],
          ),
        if (s != null)
          Align(
            alignment: Alignment.centerLeft,
            child: KitTextButton(
              label: 'Voir le justificatif',
              small: true,
              onPressed: () => onView(s),
            ),
          ),
      ],
    );
  }
}
