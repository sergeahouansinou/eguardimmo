import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_section.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../models/mandate_documents.dart';

class const MandateDocumentsSection({
  super.key,
  required final LoadState<List<MandateDocument>> state,
  required final Map<String, String> fileNames,
  required final bool canShare,
  required final bool busy,
  required final VoidCallback onRetry,
  required final VoidCallback onShare,
  required final ValueChanged<MandateDocument> onOpen,
  required final ValueChanged<MandateDocument> onUnshare,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AsyncSection<List<MandateDocument>>(
          title: 'Pièces partagées avec le mandant',
          state: state,
          onRetry: onRetry,
          emptyMessage: 'Aucune pièce partagée avec le mandant.',
          isEmpty: (items) => items.isEmpty,
          builder: (context, items) => RuledColumn(
            children: [
              for (final document in items)
                _DocumentRow(
                  document: document,
                  name: fileNames[document.storedFileId],
                  canUnshare: canShare && document.isShared,
                  busy: busy,
                  onOpen: () => onOpen(document),
                  onUnshare: () => onUnshare(document),
                ),
            ],
          ),
        ),
        if (canShare) ...[
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: busy ? null : onShare,
              child: const Text('Partager une pièce'),
            ),
          ),
        ],
      ],
    );
  }
}

class const _DocumentRow({
  required final MandateDocument document,
  required final String? name,
  required final bool canUnshare,
  required final bool busy,
  required final VoidCallback onOpen,
  required final VoidCallback onUnshare,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final detail = [
      document.kind.label,
      if (document.uploadedByOwner) 'déposée par le propriétaire',
      if (document.sharedAt case final at?)
        'partagée le ${Formatters.dateLong(at.toLocal())}',
      if (!document.isShared) 'partage retiré',
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RegisterRow(
          title: name ?? 'Pièce du mandat',
          subtitle: detail,
          onTap: onOpen,
        ),
        if (canUnshare)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.md),
              child: TextButton(
                onPressed: busy ? null : onUnshare,
                child: const Text('Retirer le partage'),
              ),
            ),
          ),
      ],
    );
  }
}
