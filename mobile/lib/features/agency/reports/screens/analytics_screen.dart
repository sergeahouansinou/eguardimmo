import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/file_sharer.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../models/analytics_models.dart';
import '../models/analytics_period.dart';
import '../models/finance_models.dart';
import '../viewmodels/analytics_viewmodel.dart';
import '../viewmodels/finance_viewmodels.dart';
import '../widgets/analytics_filters.dart';
import '../widgets/analytics_overview.dart';
import '../widgets/finance_aging_view.dart';
import '../widgets/finance_occupancy_view.dart';
import '../widgets/finance_revenue_view.dart';

class const AnalyticsScreen({super.key}) extends StatefulWidget {
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState() extends State<AnalyticsScreen> {
  static const _labels = [
    'Vue d’ensemble',
    'Recettes et dépenses',
    'Occupation',
    'Impayés',
  ];
  int _tab = 0;

  AnalyticsViewModel get _analytics => context.read<AnalyticsViewModel>();

  void _openTab(int index) {
    setState(() => _tab = index);
    _showTab(index, _analytics.period);
  }

  Future<void> _showTab(int index, AnalyticsPeriod period) => switch (index) {
    1 => context.read<FinanceRevenueViewModel>().show(period),
    2 => context.read<FinanceOccupancyViewModel>().show(period),
    3 => context.read<FinanceAgingViewModel>().ensureLoaded(),
    _ => Future.value(),
  };

  Future<void> _selectPeriod(AnalyticsPeriod period) async {
    final analytics = _analytics;
    await Future.wait([analytics.selectPeriod(period), _showTab(_tab, period)]);
  }

  Future<void> _export() async {
    final viewModel = _analytics;
    final sharer = context.read<FileSharer>();
    final file = await viewModel.export();
    if (file == null) return;
    final range = viewModel.query;
    await sharer.share(
      file.bytes,
      fileName: file.fileName ?? 'analytique-${range.from}-${range.to}.csv',
      mimeType: 'text/csv',
    );
  }

  @override
  Widget build(BuildContext context) {
    final analytics = context.watch<AnalyticsViewModel>();
    return SubPageScaffold(
      title: 'Analytique',
      fallbackRoute: RouteName.agencyReportsHome,
      action: _tab == 0
          ? AppIconButton(
              icon: Icons.ios_share_rounded,
              tooltip: 'Exporter en CSV',
              onPressed: analytics.exporting ? null : _export,
            )
          : null,
      bottom: UnderlineTabs(
        labels: _labels,
        selectedIndex: _tab,
        onChanged: _openTab,
      ),
      body: switch (_tab) {
        1 => _FinanceTab<FinanceRevenueExpenses, FinanceRevenueViewModel>(
          analytics: analytics,
          onPeriod: _selectPeriod,
          builder: (data) => FinanceRevenueView(data: data),
        ),
        2 => _FinanceTab<FinanceOccupancy, FinanceOccupancyViewModel>(
          analytics: analytics,
          onPeriod: _selectPeriod,
          builder: (data) => FinanceOccupancyView(data: data),
        ),
        3 => _AgingTab(),
        _ => RefreshIndicator(
          onRefresh: analytics.load,
          child: AsyncBody<AgencyAnalytics>(
            state: analytics.state,
            onRetry: analytics.load,
            builder: (context, data) => AnalyticsOverview(
              viewModel: analytics,
              analytics: data,
              display: context.read<ListDisplayController<AnalyticsMandant>>(),
              onPeriod: _selectPeriod,
            ),
          ),
        ),
      },
    );
  }
}

class const _FinanceTab<T extends Object, V extends FinancePeriodViewModel<T>>({
  required final AnalyticsViewModel analytics,
  required final ValueChanged<AnalyticsPeriod> onPeriod,
  required final Widget Function(T data) builder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<V>();
    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: AsyncBody<T>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            PeriodChips(selected: analytics.period, onSelected: onPeriod),
            const SizedBox(height: AppSpacing.section),
            builder(data),
          ],
        ),
      ),
    );
  }
}

class const _AgingTab() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<FinanceAgingViewModel>();
    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: AsyncBody<FinanceAging>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [FinanceAgingView(data: data)],
        ),
      ),
    );
  }
}
