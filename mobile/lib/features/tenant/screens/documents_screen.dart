import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/register_row.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../models/lease_document.dart';
import '../viewmodels/tenant_leases_viewmodels.dart';

class const DocumentsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantDocumentsViewModel>();
    final theme = Theme.of(context);
    return SubPageScaffold(
      title: 'Documents',
      fallbackRoute: RouteName.tenantHome,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<List<LeaseDocuments>>(
          skeleton: SkeletonKind.list,
          state: viewModel.state,
          onRetry: viewModel.load,
          isEmpty: (groups) => groups.every((g) => g.documents.isEmpty),
          emptyMessage:
              'Votre agence n’a partagé aucun document pour le moment.',
          builder: (context, groups) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              for (final group in groups)
                if (group.documents.isNotEmpty) ...[
                  SectionLabel(title: 'Bail ${group.leaseReference}'),
                  RuledGroup(
                    children: [
                      for (final document in group.documents)
                        _DocumentRow(document: document),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.section),
                ],
              Text(
                'Le téléchargement des documents n’est pas encore disponible dans l’application.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.palette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _DocumentRow({required final LeaseDocument document})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final details = [
      ?document.fileName,
      if (document.sizeBytes case final size?) Formatters.fileSize(size),
      if (document.sharedAt case final shared?)
        'partagé le ${Formatters.dateLong(shared.toLocal())}',
    ];
    return RegisterRow(
      icon: Icons.description_outlined,
      iconTone: PillTone.info,
      title: document.kindLabel,
      subtitle: details.isEmpty ? null : details.join(' · '),
    );
  }
}
