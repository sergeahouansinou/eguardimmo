import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/services/api_client.dart';
import '../../../core/services/app_clock.dart';
import 'models/attestation.dart';
import 'models/finance_models.dart';
import 'models/hub_period.dart';
import 'models/report_periods.dart';
import 'services/analytics_service.dart';
import 'services/attestations_service.dart';
import 'services/reports_access_service.dart';
import 'services/reports_service.dart';
import 'viewmodels/attestations_viewmodel.dart';
import 'viewmodels/finance_viewmodels.dart';
import 'viewmodels/period_figure_viewmodel.dart';
import 'viewmodels/reports_access_viewmodel.dart';
import 'viewmodels/reports_board_viewmodel.dart';
import 'viewmodels/reports_list_viewmodel.dart';

List<SingleChildWidget> _shared(String organization) => [
  Provider(create: (c) => ReportsService(c.read<ApiClient>())),
  Provider(create: (c) => ReportsAccessService(c.read<ApiClient>())),
  Provider(create: (c) => AnalyticsService(c.read<ApiClient>())),
  ChangeNotifierProvider(
    create: (c) =>
        ReportsAccessViewModel(c.read<ReportsAccessService>(), organization)
          ..load(),
  ),
];

List<SingleChildWidget> reportsHomeProviders(String organization) => [
  ..._shared(organization),
  ChangeNotifierProvider(
    create: (c) =>
        ReportsListViewModel(c.read<ReportsService>(), organization)..load(),
  ),
  ChangeNotifierProvider(
    create: (c) => ReportsBoardViewModel(
      c.read<ReportsService>(),
      organization,
      ReportPeriods.lastMonth(c.read<AppClock>().now()),
    )..load(),
  ),
  ChangeNotifierProvider(
    create: (c) => PeriodFigureViewModel<FinanceRevenueExpenses>(
      (from, to) =>
          c.read<AnalyticsService>().revenueExpenses(organization, from, to),
      c.read<AppClock>(),
    )..load(),
  ),
  ChangeNotifierProvider(
    create: (c) => PeriodFigureViewModel<FinanceOccupancy>(
      (from, to) =>
          c.read<AnalyticsService>().occupancy(organization, from, to),
      c.read<AppClock>(),
    )..load(),
  ),
  ChangeNotifierProvider(
    create: (c) =>
        FinanceAgingViewModel(c.read<AnalyticsService>(), organization)
          ..ensureLoaded(),
  ),
];

List<SingleChildWidget> reportDetailProviders(
  String organization, {
  HubPeriod period = HubPeriod.year,
}) => [
  ..._shared(organization),
  ChangeNotifierProvider(
    create: (c) => PeriodFigureViewModel<FinanceRevenueExpenses>(
      (from, to) =>
          c.read<AnalyticsService>().revenueExpenses(organization, from, to),
      c.read<AppClock>(),
      initial: period,
    ),
  ),
  ChangeNotifierProvider(
    create: (c) => PeriodFigureViewModel<FinanceOccupancy>(
      (from, to) =>
          c.read<AnalyticsService>().occupancy(organization, from, to),
      c.read<AppClock>(),
      initial: period,
    ),
  ),
  ChangeNotifierProvider(
    create: (c) =>
        FinanceAgingViewModel(c.read<AnalyticsService>(), organization),
  ),
];

List<SingleChildWidget> attestationsProviders(
  String organization, {
  String? leaseId,
  AttestationType? type,
}) => [
  ..._shared(organization),
  Provider(create: (c) => AttestationsService(c.read<ApiClient>())),
  ChangeNotifierProvider(
    create: (c) => AttestationsViewModel(
      c.read<AttestationsService>(),
      organization,
      c.read<AppClock>().now,
      initialLeaseId: leaseId,
      initialType: type ?? AttestationType.rent,
    )..load(),
  ),
];
