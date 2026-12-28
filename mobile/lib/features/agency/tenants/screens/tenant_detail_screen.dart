import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/async_body.dart';
import '../../documents/models/library_document.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_dock.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../../leases/models/lease_action_args.dart';
import '../../money/rent/models/payment_commands.dart';
import '../../money/rent/rent_route_names.dart';
import '../../shared/lookup_models.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/opening_balance_args.dart';
import '../models/tenant_detail.dart';
import '../models/tenant_lease_facts.dart';
import '../models/tenant_party.dart';
import '../models/tenant_receipts.dart';
import '../viewmodels/tenants_viewmodels.dart';
import '../widgets/detail/tenant_actions.dart';
import '../widgets/detail/tenant_documents_tab.dart';
import '../widgets/detail/tenant_header.dart';
import '../widgets/detail/tenant_info_tab.dart';
import '../widgets/detail/tenant_leases_tab.dart';
import '../widgets/detail/tenant_money_tabs.dart';
import '../widgets/detail/tenant_shortcuts.dart';
import '../widgets/detail/tenant_tab_bar.dart';
import '../widgets/tenant_dialog.dart';
import '../widgets/tenant_file_sheet.dart';
import '../widgets/tenant_icons.dart';

/// Fiche locataire : héros, finances, logement, raccourcis et cinq onglets.
class const TenantDetailScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  @override
  State<TenantDetailScreen> createState() => _TenantDetailScreenState();
}

class _TenantDetailScreenState() extends State<TenantDetailScreen> {
  late int _tab = widget.initialTab.clamp(0, TenantTabs.labels.length - 1);

  Future<void> _open(String route, {Object? arguments}) async {
    final viewModel = context.read<TenantDetailViewModel>();
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (mounted) await viewModel.load();
  }

  Future<void> _collect(TenantDetail detail) {
    final lease = detail.liveLease ?? detail.currentLease;
    final unpaid = TenantReceipts.finances(
      TenantReceipts.of(detail.installments),
      detail.currency,
    ).unpaid;
    return _open(
      RentRoutes.newPayment,
      arguments: lease == null
          ? null
          : PaymentTarget(
              leaseId: lease.line.leaseId,
              suggested: unpaid.minor > 0 ? unpaid : null,
            ),
    );
  }

  Future<void> _pickFile(bool identity) async {
    final viewModel = context.read<TenantDetailViewModel>();
    final file = await pickTenantFile(
      context,
      title: identity ? 'Remplacer la pièce d’identité' : 'Ajouter un document',
      cameraLabel: 'Appareil photo',
      galleryLabel: 'Galerie photo',
    );
    if (file == null || !mounted) return;
    final result = identity
        ? await viewModel.replaceIdentity(file)
        : await viewModel.addDocument(file);
    if (!mounted) return;
    TenantActions.report(
      context,
      result,
      identity ? 'Pièce d’identité mise à jour' : 'Document ajouté',
    );
  }

  Future<void> _archiveDocument(LibraryDocument document) async {
    final viewModel = context.read<TenantDetailViewModel>();
    final confirmed = await showTenantConfirm(
      context,
      title: 'Archiver ce document ?',
      message:
          '« ${document.file.name} » quitte la liste ; il reste conservé et peut être restauré depuis les documents de l’agence.',
      confirmLabel: 'Archiver',
    );
    if (!confirmed || !mounted) return;
    final result = await viewModel.archiveDocument(document);
    if (!mounted) return;
    TenantActions.report(context, result, 'Document archivé');
  }

  Widget? _dock(TenantDetailViewModel viewModel, TenantDetail detail) {
    final lease = detail.liveLease ?? detail.currentLease;
    return switch (_tab) {
      TenantTabs.receipts => KitDock(
        primaryLabel: 'Actions et relances',
        primaryIcon: KitIcons.bell,
        onPrimary: () => _open(
          RouteName.agencyTenantReceipts,
          arguments: ResourceArgs(viewModel.partyId),
        ),
      ),
      TenantTabs.payments when lease != null => KitDock(
        primaryLabel: 'Enregistrer un paiement',
        primaryIcon: KitIcons.plus,
        onPrimary: () => _collect(detail),
      ),
      _ => null,
    };
  }

  List<Widget> _tabBody(
    TenantDetailViewModel viewModel,
    TenantDetail detail,
    bool canWrite,
    List<TenantReceipt> receipts,
  ) {
    return switch (_tab) {
      TenantTabs.infos => [
        TenantInfoTab(
          detail: detail,
          receipts: receipts,
          onSeeDocuments: () => setState(() => _tab = TenantTabs.documents),
        ),
      ],
      TenantTabs.leases => [
        TenantLeasesTab(
          leases: detail.leases,
          onOpen: (lease) => _open(
            RouteName.agencyLease,
            arguments: ResourceArgs(lease.line.leaseId),
          ),
          onOpeningBalance: canWrite
              ? (lease) => _open(
                  RouteName.agencyTenantOpeningBalance,
                  arguments: OpeningBalanceArgs(
                    partyId: viewModel.partyId,
                    leaseId: lease.line.leaseId,
                  ),
                )
              : null,
        ),
      ],
      TenantTabs.receipts => [
        TenantReceiptsList(
          receipts: receipts,
          onOpen: (receipt) => _open(
            RentRoutes.installment,
            arguments: ResourceArgs(receipt.id),
          ),
        ),
      ],
      TenantTabs.payments => [
        TenantPaymentsList(
          payments: detail.payments,
          onOpen: (payment) =>
              _open(RentRoutes.payment, arguments: ResourceArgs(payment.id)),
        ),
      ],
      _ => [
        TenantDocumentsTab(
          documents: detail.documents,
          canWrite: canWrite,
          onReplaceIdentity: () => _pickFile(true),
          onAdd: () => _pickFile(false),
          onView: (document) => TenantActions.view(
            context,
            document,
            viewModel.documentPath(document),
          ),
          onDownload: (document) => TenantActions.download(
            context,
            document,
            viewModel.documentPath(document),
          ),
          onArchive: _archiveDocument,
        ),
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantDetailViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    final canWrite = access?.partiesWrite ?? false;
    final detail = viewModel.state.dataOrNull;
    return KitScreen(
      title: 'Locataire',
      actions: [
        if (canWrite && detail != null)
          KitIconButton(
            icon: TenantIcons.edit,
            tooltip: 'Modifier',
            size: 18,
            onPressed: () => _open(
              RouteName.agencyTenantEdit,
              arguments: ResourceArgs(viewModel.partyId),
            ),
          ),
      ],
      dock: detail == null ? null : _dock(viewModel, detail),
      body: AsyncBody<TenantDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, detail) {
          final receipts = TenantReceipts.of(detail.installments);
          final lease = detail.liveLease;
          final facts = lease == null ? null : TenantLeaseFacts(lease);
          final phone = detail.profile.primary(ContactType.phone)?.value;
          final email = detail.profile.primary(ContactType.email)?.value;
          return KitList(
            onRefresh: viewModel.load,
            children: [
              TenantHero(profile: detail.profile, state: detail.state),
              TenantFinancesRow(
                finances: TenantReceipts.finances(receipts, detail.currency),
              ),
              if (facts != null) ...[
                const KitSection(title: 'Logement occupé'),
                TenantOccupiedCard(
                  title: facts.title,
                  subtitle: facts.unitReference == null
                      ? null
                      : 'Unité : ${facts.unitReference}',
                  onTap: () {
                    final id = facts.propertyId;
                    if (id == null) return;
                    _open(
                      RouteName.agencyProperty,
                      arguments: ResourceArgs(id),
                    );
                  },
                ),
              ],
              TenantShortcuts(
                onCall: phone == null
                    ? null
                    : () => TenantActions.call(context, phone),
                onMail: email == null
                    ? null
                    : () => TenantActions.mail(context, email),
                onCollect: detail.currentLease == null
                    ? null
                    : () => _collect(detail),
                onNewLease: () => _open(
                  RouteName.agencyLeaseForm,
                  arguments: LeaseFormArgs(
                    tenant: PartyOption(
                      id: detail.profile.id,
                      name: detail.profile.displayName,
                      kind: detail.profile.kind.key,
                      email: email,
                      phone: phone,
                    ),
                  ),
                ),
              ),
              TenantTabBar(
                labels: TenantTabs.labels,
                selected: _tab,
                onChanged: (index) => setState(() => _tab = index),
              ),
              ..._tabBody(viewModel, detail, canWrite, receipts),
            ],
          );
        },
      ),
    );
  }
}
