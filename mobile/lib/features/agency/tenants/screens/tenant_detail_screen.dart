import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/documents/document_viewer.dart';
import '../../../../core/media/media_repository.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../../recovery/models/debt_row.dart';
import '../../recovery/models/open_case_target.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/tenant_detail.dart';
import '../models/tenant_party.dart';
import '../viewmodels/tenants_viewmodels.dart';
import '../widgets/invite_sheet.dart';
import '../widgets/tenant_debt_tab.dart';
import '../widgets/tenant_leases_tab.dart';
import '../widgets/tenant_money_tabs.dart';
import '../widgets/tenant_overview_tab.dart';

/// Fiche locataire : identité, baux, dette et relances, paiements, documents.
class const TenantDetailScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  @override
  State<TenantDetailScreen> createState() => _TenantDetailScreenState();
}

class _TenantDetailScreenState()
    extends State<TenantDetailScreen>
    with WriteReporting<TenantDetailScreen> {
  static const _labels = ['Aperçu', 'Baux', 'Dette', 'Paiements', 'Documents'];
  late int _tab = widget.initialTab.clamp(0, _labels.length - 1);

  Future<void> _remind(TenantDetailViewModel viewModel, DebtRow debt) async {
    final confirmed = await confirmAction(
      context,
      title: 'Relancer ${debt.partyName} ?',
      message:
          'Une notification de rappel part dans l’espace du locataire. '
          'Il ne reçoit pas deux relances le même jour.',
      confirmLabel: 'Envoyer la relance',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    final done = await report(() => viewModel.remind(debt), 'Relance traitée.');
    if (done && mounted) {
      final outcome = viewModel.lastReminder?.outcome;
      if (outcome != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(outcome.label)));
      }
    }
  }

  Future<void> _invite(
    TenantDetailViewModel viewModel,
    TenantProfile profile,
  ) async {
    final email = await showAppSheet<String>(
      context,
      builder: (_) => InviteSheet(
        initialEmail: profile.primary(ContactType.email)?.value ?? '',
      ),
    );
    if (email == null || !mounted) return;
    await report(() => viewModel.inviteAccess(email), 'Invitation envoyée.');
  }

  Future<void> _revoke(TenantDetailViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Révoquer l’accès du locataire ?',
      message: 'Le locataire ne pourra plus ouvrir son espace avant une nouvelle invitation.',
      confirmLabel: 'Révoquer',
      keepLabel: 'Revenir',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await report(viewModel.revokeAccess, 'Accès révoqué.');
  }

  Future<void> _archive(
    TenantDetailViewModel viewModel,
    TenantProfile profile,
  ) async {
    final archive = !profile.isArchived;
    final confirmed = await confirmAction(
      context,
      title: archive ? 'Archiver ce locataire ?' : 'Restaurer ce locataire ?',
      message: archive
          ? 'La fiche reste consultable et ses données sont conservées.'
          : 'La fiche redevient active.',
      confirmLabel: archive ? 'Archiver' : 'Restaurer',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    await report(
      () => viewModel.setArchived(archived: archive),
      archive ? 'Locataire archivé.' : 'Locataire restauré.',
    );
  }

  Future<void> _openDocument(String title, String path) {
    final media = context.read<MediaRepository>();
    return showDocumentViewer(
      context,
      title: title,
      fileName: '$title.pdf',
      load: () => media.document(path),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantDetailViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    final canWriteParties = access?.partiesWrite ?? false;
    final canWriteRecovery = access?.recoveryWrite ?? false;
    final detail = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: detail?.profile.displayName ?? 'Locataire',
      fallbackRoute: RouteName.agencyTenantsHome,
      action: canWriteParties && detail != null
          ? PopupMenuButton<String>(
              tooltip: 'Actions',
              onSelected: (value) => switch (value) {
                'edit' => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyTenantEdit,
                  arguments: ResourceArgs(viewModel.partyId),
                ).then((_) => viewModel.load()),
                _ => _archive(viewModel, detail.profile),
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Modifier')),
                PopupMenuItem(
                  value: 'archive',
                  child: Text(
                    detail.profile.isArchived ? 'Restaurer' : 'Archiver',
                  ),
                ),
              ],
            )
          : null,
      bottom: UnderlineTabs(
        labels: _labels,
        selectedIndex: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      body: AsyncBody<TenantDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, detail) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              if (writeError case final message?) ...[
                InlineMessage(message: message),
                const SizedBox(height: AppSpacing.md),
              ],
              switch (_tab) {
                0 => TenantOverviewTab(
                  detail: detail,
                  canWrite: canWriteParties,
                  onInvite: () => _invite(viewModel, detail.profile),
                  onRevoke: () => _revoke(viewModel),
                ),
                1 => TenantLeasesTab(
                  leases: detail.leases,
                  partyId: detail.profile.id,
                ),
                2 => TenantDebtTab(
                  account: detail.account,
                  canWrite: canWriteRecovery,
                  busy: viewModel.busy,
                  onRemind: (debt) => _remind(viewModel, debt),
                  onOpenCase: (debt) => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.agencyRecoveryCase,
                    arguments: ResourceArgs(debt.recoveryCase!.id),
                  ).then((_) => viewModel.load()),
                  onStartCase: (debt) => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.agencyRecoveryOpen,
                    arguments: ItemArgs(
                      OpenCaseTarget(debt.partyId, debt.leaseId),
                    ),
                  ).then((_) => viewModel.load()),
                ),
                3 => TenantPaymentsTab(
                  installments: detail.installments,
                  payments: detail.payments,
                ),
                _ => TenantDocumentsTab(
                  installments: detail.installments,
                  onOpen: _openDocument,
                  noticePath: viewModel.noticePath,
                  receiptPath: viewModel.receiptPath,
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}
