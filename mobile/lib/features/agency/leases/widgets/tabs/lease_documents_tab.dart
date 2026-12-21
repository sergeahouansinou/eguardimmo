import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/media/media_repository.dart';
import '../../../../../core/services/api_client.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../models/lease_action_args.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_follow_up.dart';
import '../../services/lease_follow_up_service.dart';
import '../../viewmodels/lease_follow_up_viewmodels.dart';
import '../lease_async_group.dart';
import 'lease_rent_tab.dart';

class const LeaseDocumentsTab({
  super.key,
  required final String organization,
  required final Lease lease,
  required final bool canWrite,
  required final LeaseActionOpener onAction,
  required final void Function(String message) onFailure,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseDocumentsViewModel>();
    final service = context.read<LeaseFollowUpService>();
    final media = context.read<MediaRepository>();
    final api = context.read<ApiClient>();
    final names = {
      for (final line in lease.parties) line.party.id: line.party.label,
    };
    Future<void> remove(LeaseDocument document) async {
      final confirmed = await confirmAction(
        context,
        title: 'Retirer cette pièce ?',
        message:
            'Les locataires ne la verront plus. Le fichier reste conservé.',
        confirmLabel: 'Retirer la pièce',
      );
      if (!confirmed) return;
      final result = await viewModel.revoke(document);
      if (result is WriteRefused) onFailure(result.message);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Bail'),
        RuledGroup(
          children: [
            if (lease.signedFileId case final fileId?)
              RegisterRow(
                title: 'Bail signé',
                subtitle: 'Fichier joint à la signature',
                onTap: () => showDocumentViewer(
                  context,
                  title: 'Bail signé',
                  fileName: 'bail-${lease.reference}-signe',
                  load: () =>
                      media.document(service.filePath(organization, fileId)),
                ),
              )
            else
              const RegisterRow(
                title: 'Bail signé',
                subtitle: 'Aucun fichier signé n’a été joint.',
              ),
            RegisterRow(
              title: 'Fiche du bail (PDF)',
              subtitle: 'Générée à partir des informations du bail',
              onTap: () => showDocumentViewer(
                context,
                title: 'Fiche du bail',
                fileName: 'bail-${lease.reference}.pdf',
                load: () => api.fetchFile(
                  service.contractPath(organization, lease.id),
                  maxBytes: MediaRepository.maxDocumentBytes,
                  allowedContentTypes: ApiClient.pdfContentTypes,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        LeaseAsyncGroup<LeaseDocument>(
          title: 'Pièces partagées aux locataires',
          state: viewModel.state,
          onRetry: viewModel.load,
          emptyMessage: 'Aucune pièce n’est partagée aux locataires.',
          rowBuilder: (context, document) => RegisterRow(
            title: document.kind.label,
            subtitle:
                'Partagée le ${Formatters.dateLong(document.sharedAt)} · '
                '${document.partyId == null ? 'Tous les locataires' : names[document.partyId] ?? 'Un locataire'}',
            onTap: () => showDocumentViewer(
              context,
              title: document.kind.label,
              load: () => media.document(
                service.filePath(organization, document.storedFileId),
              ),
            ),
            status: canWrite
                ? TextButton(
                    onPressed: viewModel.busy ? null : () => remove(document),
                    child: const Text('Retirer'),
                  )
                : null,
          ),
        ),
        if (canWrite && lease.canDocuments) ...[
          const SizedBox(height: AppSpacing.md),
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              TextButton(
                onPressed: () => onAction(LeaseActionKind.shareDocument),
                child: const Text('Partager une pièce'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
