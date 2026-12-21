import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/supplier_detail.dart';
import '../models/supplier_profile.dart';
import '../viewmodels/supplier_detail_viewmodel.dart';
import '../widgets/supplier_documents_tab.dart';
import '../widgets/supplier_info_tab.dart';
import '../widgets/supplier_interventions_tab.dart';
import '../widgets/supplier_invoices_tab.dart';

class const SupplierDetailScreen({super.key}) extends StatefulWidget {
  static const tabs = ['Infos', 'Interventions', 'Factures', 'Documents'];

  @override
  State<SupplierDetailScreen> createState() => _SupplierDetailScreenState();
}

class _SupplierDetailScreenState()
    extends State<SupplierDetailScreen>
    with WriteReporting<SupplierDetailScreen> {
  int _tab = 0;
  final _visited = {0};

  static ({String title, String message, String confirm, String done}) _copy(
    SupplierAction action,
  ) => switch (action) {
    SupplierAction.suspend => (
      title: 'Suspendre ce prestataire ?',
      message: 'Il ne pourra plus être choisi pour de nouvelles interventions.',
      confirm: 'Suspendre',
      done: 'Prestataire suspendu.',
    ),
    SupplierAction.activate => (
      title: 'Réactiver ce prestataire ?',
      message: 'Il redeviendra disponible pour les interventions.',
      confirm: 'Réactiver',
      done: 'Prestataire réactivé.',
    ),
    SupplierAction.archive => (
      title: 'Archiver ce prestataire ?',
      message:
          'Son historique est conservé, mais un prestataire archivé ne peut '
          'pas être réactivé.',
      confirm: 'Archiver',
      done: 'Prestataire archivé.',
    ),
  };

  Future<void> _change(
    SupplierDetailViewModel viewModel,
    SupplierAction action,
  ) async {
    final copy = _copy(action);
    final confirmed = await confirmAction(
      context,
      title: copy.title,
      message: copy.message,
      confirmLabel: copy.confirm,
      keepLabel: 'Revenir',
      destructive: action != SupplierAction.activate,
    );
    if (confirmed) {
      await report(() => viewModel.changeStatus(action), copy.done);
    }
  }

  Future<void> _edit(
    SupplierDetailViewModel viewModel,
    SupplierProfile profile,
  ) async {
    final saved = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencySupplierForm,
      arguments: ItemArgs<SupplierProfile>(profile),
    );
    if (saved == true && mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SupplierDetailViewModel>();
    final access = context.watch<AgencyAccessViewModel>();
    final detail = viewModel.state.dataOrNull;
    final canWrite = access.state.dataOrNull?.maintenanceWrite ?? false;
    return SubPageScaffold(
      title: detail?.profile.name ?? 'Prestataire',
      fallbackRoute: RouteName.agencySuppliers,
      action: detail != null && canWrite && detail.profile.canEdit
          ? TextButton(
              onPressed: viewModel.busy
                  ? null
                  : () => _edit(viewModel, detail.profile),
              child: const Text('Modifier'),
            )
          : null,
      bottom: detail == null
          ? null
          : UnderlineTabs(
              labels: SupplierDetailScreen.tabs,
              selectedIndex: _tab,
              onChanged: (index) => setState(() {
                _tab = index;
                _visited.add(index);
              }),
            ),
      body: AsyncBody<SupplierDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, detail) => IndexedStack(
          index: _tab,
          children: [
            RefreshIndicator(
              onRefresh: () => Future.wait([viewModel.load(), access.load()]),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.screenGutter),
                children: [
                  SupplierInfoTab(
                    detail: detail,
                    canWrite: canWrite,
                    busy: viewModel.busy || viewModel.state.isLoading,
                    writeError: writeError,
                    onAction: (action) => _change(viewModel, action),
                    onRetryContact: viewModel.load,
                  ),
                ],
              ),
            ),
            if (_visited.contains(1))
              SupplierInterventionsTab(
                organization: viewModel.organization,
                partyId: detail.profile.partyId,
              )
            else
              const SizedBox.shrink(),
            if (_visited.contains(2))
              SupplierInvoicesTab(
                organization: viewModel.organization,
                partyId: detail.profile.partyId,
              )
            else
              const SizedBox.shrink(),
            if (_visited.contains(3))
              SupplierDocumentsTab(
                organization: viewModel.organization,
                partyId: detail.profile.partyId,
                canWrite: canWrite,
              )
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }
}
