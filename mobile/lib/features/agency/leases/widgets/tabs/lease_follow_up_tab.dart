import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/media/media_repository.dart';
import '../../../../../core/services/api_client.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/state/load_state.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/skeleton.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../models/lease_action_args.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_follow_up.dart';
import '../../services/lease_follow_up_service.dart';
import '../../viewmodels/lease_follow_up_viewmodels.dart';

class const LeaseFollowUpTab({
  super.key,
  required final String organization,
  required final Lease lease,
  required final bool canWrite,
  required final void Function(LeaseActionArgs args) onAction,
  required final void Function(String message) onFailure,
  required final void Function(String message) onSuccess,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseFollowUpViewModel>();
    final state = viewModel.state;
    final data = state.dataOrNull;
    if (data == null) {
      return switch (state) {
        Failed<LeaseFollowUp>(:final message) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InlineMessage(message: message),
            TextButton(
              onPressed: viewModel.load,
              child: const Text('Réessayer'),
            ),
          ],
        ),
        _ => const Skeleton(kind: SkeletonKind.list),
      };
    }
    final names = {
      for (final line in lease.parties) line.party.id: line.party.label,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state case Failed<LeaseFollowUp>(:final message)) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.md),
        ],
        _Notices(
          organization: organization,
          lease: lease,
          notices: data.notices,
          names: names,
          canWrite: canWrite,
          onAction: onAction,
        ),
        const SizedBox(height: AppSpacing.section),
        _Insurance(
          organization: organization,
          lease: lease,
          overview: data.insurance,
          names: names,
          canWrite: canWrite,
          viewModel: viewModel,
          onAction: onAction,
          onFailure: onFailure,
          onSuccess: onSuccess,
        ),
      ],
    );
  }
}

class const _Notices({
  required final String organization,
  required final Lease lease,
  required final List<NoticeRequest> notices,
  required final Map<String, String> names,
  required final bool canWrite,
  required final void Function(LeaseActionArgs args) onAction,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final service = context.read<LeaseFollowUpService>();
    final media = context.read<MediaRepository>();
    final api = context.read<ApiClient>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Demandes de congé'),
        if (notices.isEmpty)
          Text(
            'Aucune demande de congé n’a été déposée par les locataires.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          for (final request in notices) ...[
            RegisterRow(
              title: names[request.partyId] ?? 'Un locataire',
              subtitle:
                  'Départ souhaité le ${Formatters.dateLong(request.requestedDepartureOn)} · '
                  'au plus tôt le ${Formatters.dateLong(request.earliestDepartureOn)}',
              status: StatusPill(
                label: request.status.label,
                tone: request.status.tone,
              ),
              note: request.receivedOn == null
                  ? null
                  : 'Reçue le ${Formatters.dateLong(request.receivedOn!)}',
            ),
            ActionRow(
              alignment: WrapAlignment.start,
              children: [
                if (request.hasProof)
                  TextButton(
                    onPressed: () => showDocumentViewer(
                      context,
                      title: 'Justificatif',
                      load: () => api.fetchFile(
                        service.noticeProofPath(organization, request.id),
                        maxBytes: MediaRepository.maxDocumentBytes,
                        allowedContentTypes: null,
                      ),
                    ),
                    child: const Text('Justificatif'),
                  ),
                if (request.letterFileId case final fileId?)
                  TextButton(
                    onPressed: () => showDocumentViewer(
                      context,
                      title: 'Lettre de congé',
                      load: () => media.document(
                        service.filePath(organization, fileId),
                      ),
                    ),
                    child: const Text('Lettre'),
                  ),
                if (canWrite && request.canAcknowledge)
                  TextButton(
                    onPressed: () => onAction(
                      LeaseActionArgs(
                        kind: LeaseActionKind.acknowledgeNotice,
                        leaseId: lease.id,
                        targetId: request.id,
                      ),
                    ),
                    child: const Text('Accuser réception'),
                  ),
                if (canWrite && request.canRecord && lease.canOperate)
                  TextButton(
                    onPressed: () => onAction(
                      LeaseActionArgs(
                        kind: LeaseActionKind.notice,
                        leaseId: lease.id,
                        noticeRequestId: request.id,
                      ),
                    ),
                    child: const Text('Enregistrer le préavis'),
                  ),
              ],
            ),
          ],
      ],
    );
  }
}

class const _Insurance({
  required final String organization,
  required final Lease lease,
  required final InsuranceOverview overview,
  required final Map<String, String> names,
  required final bool canWrite,
  required final LeaseFollowUpViewModel viewModel,
  required final void Function(LeaseActionArgs args) onAction,
  required final void Function(String message) onFailure,
  required final void Function(String message) onSuccess,
}) extends StatelessWidget {
  Future<void> _remind(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Relancer les locataires ?',
      message:
          'Un rappel leur demande de déposer leur attestation d’assurance. '
          'Une seule relance est possible tous les 7 jours.',
      confirmLabel: 'Envoyer la relance',
      keepLabel: 'Annuler',
      destructive: false,
    );
    if (!confirmed) return;
    final result = await viewModel.remind();
    switch (result) {
      case WriteDone():
        onSuccess('Relance envoyée.');
      case WriteRefused(:final message):
        onFailure(message);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<LeaseFollowUpService>();
    final api = context.read<ApiClient>();
    final coverage = overview.coverage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Assurance habitation'),
        RuledFacts(
          children: [
            KeyValueRow(
              label: 'Couverture',
              value: coverage.label,
              tone: coverage.tone,
            ),
            if (overview.coverageEndsOn case final end?)
              KeyValueRow(
                label: 'Valable jusqu’au',
                value: Formatters.dateLong(end),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (overview.submissions.isEmpty)
          Text(
            'Aucune attestation n’a été déposée.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          for (final submission in overview.submissions) ...[
            RegisterRow(
              title: '${submission.insurer} · ${submission.policyNumber}',
              subtitle:
                  '${names[submission.partyId] ?? 'Un locataire'} · du ${Formatters.dateLong(submission.startsOn)} '
                  'au ${Formatters.dateLong(submission.endsOn)}',
              status: StatusPill(
                label: submission.status.label,
                tone: submission.status.tone,
              ),
              note: submission.rejectionReason?.label,
            ),
            ActionRow(
              alignment: WrapAlignment.start,
              children: [
                TextButton(
                  onPressed: () => showDocumentViewer(
                    context,
                    title: 'Attestation d’assurance',
                    load: () => api.fetchFile(
                      service.insuranceDownloadPath(
                        organization,
                        submission.id,
                      ),
                      maxBytes: MediaRepository.maxDocumentBytes,
                      allowedContentTypes: null,
                    ),
                  ),
                  child: const Text('Voir l’attestation'),
                ),
                if (canWrite && submission.isPending) ...[
                  TextButton(
                    onPressed: () => onAction(
                      LeaseActionArgs(
                        kind: LeaseActionKind.acceptInsurance,
                        leaseId: lease.id,
                        targetId: submission.id,
                      ),
                    ),
                    child: const Text('Accepter'),
                  ),
                  TextButton(
                    onPressed: () => onAction(
                      LeaseActionArgs(
                        kind: LeaseActionKind.rejectInsurance,
                        leaseId: lease.id,
                        targetId: submission.id,
                      ),
                    ),
                    child: const Text('Refuser'),
                  ),
                ],
              ],
            ),
          ],
        if (canWrite && lease.canDocuments) ...[
          const SizedBox(height: AppSpacing.sm),
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              TextButton(
                onPressed: viewModel.busy ? null : () => _remind(context),
                child: const Text('Relancer l’assurance'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
