import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/async_list_view.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../../core/widgets/underline_tabs.dart';
import '../models/installment.dart';
import '../models/lease_document.dart';
import '../models/rent_receipt.dart';
import '../viewmodels/installments_viewmodel.dart';
import '../viewmodels/rent_history_viewmodels.dart';
import '../viewmodels/tenant_downloads_viewmodel.dart';
import '../viewmodels/tenant_leases_viewmodels.dart';
import '../widgets/document_row.dart';
import '../widgets/rent_cards.dart';

class const DocumentsScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  static const tabs = ['Bail', 'Avis', 'Quittances'];
  static const noticesTab = 1;

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState() extends State<DocumentsScreen> {
  late int _tab = widget.initialTab.clamp(0, DocumentsScreen.tabs.length - 1);

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: 'Documents',
      fallbackRoute: RouteName.tenantHome,
      bottom: UnderlineTabs(
        labels: DocumentsScreen.tabs,
        selectedIndex: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      body: switch (_tab) {
        0 => const _LeaseFiles(),
        1 => const _Notices(),
        _ => const _Receipts(),
      },
    );
  }
}

List<Widget> _downloadError(BuildContext context) => [
  if (context.watch<TenantDownloadsViewModel>().error case final message?)
    InlineMessage(message: message),
];

class const _LeaseFiles() extends StatelessWidget {
  static String _detail(LeaseDocument document) {
    if (document.fileName == null) return 'Fichier indisponible';
    return [
      if (document.sharedAt case final shared?)
        'partagé le ${Formatters.dateLong(shared.toLocal())}',
      if (document.sizeBytes case final size?) Formatters.fileSize(size),
      if (!document.openable) 'à consulter sur votre espace web',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantDocumentsViewModel>();
    final downloads = context.watch<TenantDownloadsViewModel>();
    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: AsyncBody<List<LeaseDocuments>>(
        skeleton: SkeletonKind.list,
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (groups) => groups.every((g) => g.documents.isEmpty),
        emptyMessage: 'Votre agence n’a partagé aucun document pour le moment.',
        builder: (context, groups) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            for (final error in _downloadError(context)) ...[
              error,
              const SizedBox(height: AppSpacing.md),
            ],
            for (final group in groups)
              if (group.documents.isNotEmpty) ...[
                SectionLabel(title: 'Bail ${group.leaseReference}'),
                RuledGroup(
                  children: [
                    for (final document in group.documents)
                      DocumentRow(
                        title: document.kindLabel,
                        detail: _detail(document),
                        downloadLabel: 'Télécharger : ${document.kindLabel}',
                        buttonLabel: document.isPdf ? 'PDF' : 'Image',
                        busy: downloads.isBusy(
                          TenantDownloadsViewModel.leaseDocumentKey(
                            document.id,
                          ),
                        ),
                        available: document.openable,
                        onDownload: downloads.working
                            ? null
                            : (origin) => downloads.leaseDocument(
                                group.leaseId,
                                document,
                                origin: origin,
                              ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.section),
              ],
          ],
        ),
      ),
    );
  }
}

class const _Notices() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InstallmentsViewModel>();
    final downloads = context.watch<TenantDownloadsViewModel>();
    return AsyncListView<Installment>(
      state: viewModel.state.map(
        (items) => [
          for (final item in items)
            if (item.notice != null) item,
        ],
      ),
      onRefresh: viewModel.load,
      emptyMessage: 'Aucun avis d’échéance émis pour le moment.',
      header: _downloadError(context),
      itemBuilder: (context, installment) {
        final notice = installment.notice!;
        return DocumentRow(
          title: 'Avis ${notice.number}',
          amount: installment.total.text,
          detail: [
            installmentTitle(installment),
            'émis le ${Formatters.dateLong(notice.issuedOn)}',
          ].join(' · '),
          downloadLabel: 'Télécharger l’avis ${notice.number} (PDF)',
          busy: downloads.isBusy(
            TenantDownloadsViewModel.noticeKey(installment.id),
          ),
          available: true,
          onDownload: downloads.working
              ? null
              : (origin) => downloads.notice(installment, origin: origin),
        );
      },
    );
  }
}

class const _Receipts() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReceiptsViewModel>();
    final downloads = context.watch<TenantDownloadsViewModel>();
    return AsyncListView<RentReceipt>(
      state: viewModel.state,
      onRefresh: viewModel.load,
      emptyMessage: 'Aucune quittance émise pour le moment.',
      header: _downloadError(context),
      itemBuilder: (context, receipt) => DocumentRow(
        title: 'Quittance ${receipt.number}',
        amount: receipt.total.text,
        detail: [
          if (receipt.periodStart case final start?)
            Formatters.monthYear(start),
          'émise le ${Formatters.dateLong(receipt.issuedOn)}',
          if (receipt.isVoid) 'annulée',
        ].join(' · '),
        downloadLabel: 'Télécharger la quittance ${receipt.number} (PDF)',
        busy: downloads.isBusy(TenantDownloadsViewModel.receiptKey(receipt.id)),
        available: true,
        onDownload: downloads.working
            ? null
            : (origin) =>
                  downloads.receipt(receipt.id, receipt.number, origin: origin),
      ),
    );
  }
}
