import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/async_body.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_overlays.dart';
import '../../money/rent/models/payment_commands.dart';
import '../../money/rent/rent_route_names.dart';
import '../../recovery/models/debt_row.dart';
import '../../recovery/models/debtor_account.dart';
import '../../recovery/models/open_case_target.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/tenant_detail.dart';
import '../models/tenant_lease_facts.dart';
import '../models/tenant_receipts.dart';
import '../viewmodels/tenants_viewmodels.dart';
import '../widgets/detail/tenant_header.dart';
import '../widgets/detail/tenant_money_tabs.dart';
import '../widgets/detail/tenant_tab_bar.dart';
import '../widgets/receipts/receipt_sheets.dart';
import '../widgets/tenant_atoms.dart';
import '../widgets/tenant_icons.dart';

/// Onglet Quittances de la fiche, avec filtre, actions et relances.
class const TenantReceiptsScreen({super.key}) extends StatefulWidget {
  @override
  State<TenantReceiptsScreen> createState() => _TenantReceiptsScreenState();
}

class _TenantReceiptsScreenState() extends State<TenantReceiptsScreen> {
  ReceiptFilter _filter = ReceiptFilter.all;

  Future<void> _open(String route, {Object? arguments}) async {
    final viewModel = context.read<TenantDetailViewModel>();
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (mounted) await viewModel.load();
  }

  DebtRow? _debt(TenantDetail detail, TenantReceipt receipt) {
    for (final lease in detail.account?.leases ?? const <DebtorLease>[]) {
      if (lease.row.leaseId == receipt.leaseId) return lease.row;
    }
    return null;
  }

  List<DebtTimelineEntry> _reminders(
    TenantDetail detail,
    TenantReceipt receipt,
  ) {
    for (final lease in detail.account?.leases ?? const <DebtorLease>[]) {
      if (lease.row.leaseId == receipt.leaseId) {
        return [
          for (final entry in lease.timeline)
            if (entry.kind == DebtTimelineKind.reminder) entry,
        ];
      }
    }
    return const [];
  }

  Future<void> _actions(TenantDetail detail, TenantReceipt receipt) async {
    final action = await showReceiptActions(context, receipt);
    if (action == null || !mounted) return;
    switch (action) {
      case ReceiptAction.view:
        final installment = receipt.installment;
        if (receipt.state == ReceiptState.paid && installment.receipt != null) {
          await _open(
            RentRoutes.receipt,
            arguments: ResourceArgs(installment.receipt!.id),
          );
        } else {
          await _open(
            RentRoutes.installment,
            arguments: ResourceArgs(receipt.id),
          );
        }
      case ReceiptAction.addPayment:
        await _open(
          RentRoutes.newPayment,
          arguments: PaymentTarget(leaseId: receipt.leaseId),
        );
      case ReceiptAction.settle:
        await _open(
          RentRoutes.newPayment,
          arguments: PaymentTarget(
            leaseId: receipt.leaseId,
            suggested: receipt.outstanding,
          ),
        );
      case ReceiptAction.payments:
        await _open(
          RentRoutes.installment,
          arguments: ResourceArgs(receipt.id),
        );
      case ReceiptAction.reminders:
        await _showReminders(detail, receipt);
    }
  }

  Future<void> _showReminders(
    TenantDetail detail,
    TenantReceipt receipt,
  ) async {
    final viewModel = context.read<TenantDetailViewModel>();
    final access = context.read<AgencyAccessViewModel>().state.dataOrNull;
    final debt = _debt(detail, receipt);
    final canRemind = (access?.recoveryWrite ?? false) && debt != null;
    final choice = await showReceiptReminders(
      context,
      receipt: receipt,
      reminders: _reminders(detail, receipt),
      canRemind: canRemind,
      busy: viewModel.busy,
    );
    if (choice == null || !mounted || debt == null) return;
    switch (choice) {
      case ReminderChoice.remind:
        final result = await viewModel.remind(debt);
        if (!mounted) return;
        if (result case WriteRefused(:final message)) {
          showKitToast(context, message, warning: true);
          return;
        }
        final outcome = viewModel.lastReminder?.outcome;
        showKitToast(
          context,
          outcome?.label ?? 'Relance envoyée',
          warning: outcome != null && !outcome.sent,
        );
      case ReminderChoice.openCase:
        final existing = debt.recoveryCase;
        if (existing != null) {
          await _open(
            RouteName.agencyRecoveryCase,
            arguments: ResourceArgs(existing.id),
          );
        } else {
          await _open(
            RouteName.agencyRecoveryOpen,
            arguments: ItemArgs(OpenCaseTarget(debt.partyId, debt.leaseId)),
          );
        }
    }
  }

  void _goToTab(int index) {
    if (index == TenantTabs.receipts) return;
    final id = context.read<TenantDetailViewModel>().partyId;
    Navigator.pushReplacementNamed<Object?, Object?>(
      context,
      RouteName.agencyTenant,
      arguments: ResourceArgs(id, tab: index),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantDetailViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    final detail = viewModel.state.dataOrNull;
    return KitScreen(
      title: 'Locataire',
      actions: [
        if ((access?.partiesWrite ?? false) && detail != null)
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
      body: AsyncBody<TenantDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, detail) {
          final all = TenantReceipts.of(detail.installments);
          final shown = TenantReceipts.filtered(all, _filter);
          final facts = detail.currentLease == null
              ? null
              : TenantLeaseFacts(detail.currentLease!);
          return KitList(
            onRefresh: viewModel.load,
            children: [
              TenantHero(
                profile: detail.profile,
                state: detail.state,
                compact: true,
                subtitle: facts?.title,
              ),
              TenantFinancesRow(
                finances: TenantReceipts.finances(all, detail.currency),
              ),
              TenantTabBar(
                labels: TenantTabs.labels,
                selected: TenantTabs.receipts,
                onChanged: _goToTab,
              ),
              TenantSectionHeader(
                title: 'Quittances',
                trailing: KitStatusSelect(
                  label: 'Filtrer par statut',
                  options: [
                    for (final filter in ReceiptFilter.values)
                      KitSelectOption(label: filter.label),
                  ],
                  selected: _filter.index,
                  onSelected: (index) =>
                      setState(() => _filter = ReceiptFilter.values[index]),
                ),
              ),
              TenantReceiptsList(
                receipts: shown,
                onOpen: (receipt) => _open(
                  RentRoutes.installment,
                  arguments: ResourceArgs(receipt.id),
                ),
                onActions: (receipt) => _actions(detail, receipt),
                emptyMessage: all.isEmpty
                    ? 'Les quittances apparaissent dès la première échéance émise.'
                    : 'Aucune quittance ne correspond à ce filtre.',
              ),
            ],
          );
        },
      ),
    );
  }
}
