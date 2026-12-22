import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/write_reporting.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../models/installment.dart';
import '../models/installment_query.dart';
import '../models/rent_access.dart';
import '../models/rent_rows.dart';
import '../viewmodels/installments_viewmodel.dart';
import '../widgets/batch_message.dart';
import '../widgets/installment_card.dart';
import '../widgets/installment_filter_sheet.dart';
import '../widgets/installment_menu.dart';
import '../widgets/reg/reg_controls.dart';
import '../widgets/reg/reg_parts.dart';
import '../widgets/reg/reg_sheets.dart';
import '../widgets/reg/reg_style.dart';
import '../widgets/rent_navigation.dart';
import '../widgets/series_card.dart';
import '../widgets/totals_row.dart';

class const InstallmentsScreen({super.key}) extends StatefulWidget {
  @override
  State<InstallmentsScreen> createState() => _InstallmentsScreenState();
}

class _InstallmentsScreenState()
    extends State<InstallmentsScreen>
    with WriteReporting<InstallmentsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _filters(InstallmentsViewModel viewModel) async {
    final next = await showInstallmentFilters(context, viewModel.filters);
    if (next != null) await viewModel.applyFilters(next);
  }

  Future<void> _issue(InstallmentsViewModel viewModel, Installment item) async {
    final confirmed = await confirmAction(
      context,
      title: 'Émettre l’avis d’échéance ?',
      message: 'L’avis est numéroté et figé, et le loyer est appelé au grand livre. Le locataire est notifié à l’émission.',
      confirmLabel: 'Émettre l’avis',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    final done = await report(
      () => viewModel.issueNotice(item.id),
      'Avis d’échéance émis',
    );
    if (done && mounted) showRentToast(context, 'Avis d’échéance émis');
  }

  Future<void> _cancel(
    InstallmentsViewModel viewModel,
    Installment item,
  ) async {
    final reason = await askCancellationReason(
      context,
      title: 'Annuler l’échéance',
      message: 'L’appel de loyer est contrepassé au grand livre. La période reste prise : elle ne sera jamais régénérée.',
      placeholder: 'Ex. bail transféré, erreur de période…',
    );
    if (reason == null || !mounted) return;
    await report(() => viewModel.cancel(item.id, reason), 'Échéance annulée');
  }

  Future<void> _generate(
    InstallmentsViewModel viewModel,
    String leaseId,
  ) async {
    final done = await report(
      () => viewModel.generate(leaseId),
      'Génération terminée',
    );
    if (done && mounted) {
      showRentToast(
        context,
        viewModel.generation?.summary ?? 'Génération terminée',
      );
    }
  }

  void _menu(
    InstallmentsViewModel viewModel,
    InstallmentRow row,
    RentAccess access,
  ) {
    final item = row.installment;
    final organization = viewModel.organization;
    showInstallmentMenu(
      context,
      row: row,
      canRecord: access.canRecord,
      canOperate: access.canOperate,
      handlers: InstallmentMenuHandlers(
        onDetail: () => RentNavigation.detail(context, item.id),
        onRecord: () => RentNavigation.record(context, item),
        onRemind: () => RentNavigation.remind(context, item),
        onPayments: () => RentNavigation.payments(context, item.id),
        onDownloadReceipt: () =>
            RentNavigation.document(context, organization, item)?.call(),
        onDownloadNotice: () =>
            RentNavigation.document(context, organization, item)?.call(),
        onIssueNotice: () => _issue(viewModel, item),
        onCancel: () => _cancel(viewModel, item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InstallmentsViewModel>();
    final access = RentAccess(
      context.watch<MoneyAccessViewModel>().state.dataOrNull,
    );
    final ordinary = viewModel.tab == InstallmentsTab.ordinary;
    return SubPageScaffold(
      title: 'Quittances',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: ordinary
          ? StatusSelect<QuickStatus>(
              options: [
                for (final s in QuickStatus.values) (label: s.label, value: s),
              ],
              selected: viewModel.status,
              onChanged: viewModel.selectStatus,
            )
          : StatusSelect<SeriesFilter>(
              options: [
                for (final s in SeriesFilter.values) (label: s.label, value: s),
              ],
              selected: viewModel.seriesFilter,
              onChanged: viewModel.selectSeries,
            ),
      bottom: EqualTabs(
        labels: [for (final tab in InstallmentsTab.values) tab.label],
        selected: viewModel.tab.index,
        onChanged: (i) => viewModel.selectTab(InstallmentsTab.values[i]),
      ),
      body: AsyncBody<InstallmentsData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: _Content(
            viewModel: viewModel,
            data: data,
            access: access,
            search: _search,
            writeError: writeError,
            onFilters: () => _filters(viewModel),
            onMenu: (row) => _menu(viewModel, row, access),
            onGenerate: (leaseId) => _generate(viewModel, leaseId),
          ),
        ),
      ),
    );
  }
}

class const _Content({
  required final InstallmentsViewModel viewModel,
  required final InstallmentsData data,
  required final RentAccess access,
  required final TextEditingController search,
  required final String? writeError,
  required final VoidCallback onFilters,
  required final ValueChanged<InstallmentRow> onMenu,
  required final ValueChanged<String> onGenerate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ordinary = viewModel.tab == InstallmentsTab.ordinary;
    final rows = viewModel.visibleRows;
    final series = viewModel.visibleSeries;
    final totals = viewModel.totals;
    final empty = ordinary ? rows.isEmpty : series.isEmpty;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 24),
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: RegSearchField(
                controller: search,
                hint: 'Locataire, bien ou référence…',
                label: 'Rechercher une quittance',
                onChanged: viewModel.setQuery,
              ),
            ),
            FilterButton(active: viewModel.activeFilters, onPressed: onFilters),
          ],
        ),
        if (writeError case final message?) ...[
          const SizedBox(height: AppSpacing.sm),
          InlineMessage(message: message),
        ],
        if (data.truncated || data.directoryFailed) ...[
          const SizedBox(height: AppSpacing.sm),
          ListNotices(
            truncated: data.truncated,
            directoryFailed: data.directoryFailed,
          ),
        ],
        if (ordinary && totals != null) ...[
          const SizedBox(height: 10),
          TotalsRow(totals: totals),
        ],
        const SizedBox(height: 10),
        if (empty)
          const RegEmpty(
            icon: RentIcons.emptyDocs,
            title: 'Aucune quittance trouvée',
            message: 'Modifiez votre recherche ou vos filtres.',
          )
        else if (ordinary)
          RegList(
            children: [
              for (final row in rows)
                InstallmentCard(
                  key: ValueKey(row.installment.id),
                  row: row,
                  canRecord: access.canRecord,
                  onDetail: () =>
                      RentNavigation.detail(context, row.installment.id),
                  onRecord: () =>
                      RentNavigation.record(context, row.installment),
                  onDownload: RentNavigation.document(
                    context,
                    viewModel.organization,
                    row.installment,
                  ),
                  onMore: () => onMenu(row),
                ),
            ],
          )
        else
          RegList(
            children: [
              for (final row in series)
                SeriesCard(
                  key: ValueKey(row.lease.id),
                  row: row,
                  canOperate: access.canOperate,
                  busy: viewModel.busy,
                  onGenerate: () => onGenerate(row.lease.id),
                  onLease: () => RentNavigation.lease(context, row.lease.id),
                ),
            ],
          ),
      ],
    );
  }
}
