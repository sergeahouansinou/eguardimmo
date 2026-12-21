import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/display/list_display_controller.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/app_clock.dart';
import 'display/reports_display_specs.dart';
import 'models/attestation.dart';
import 'models/management_report.dart';
import 'models/report_periods.dart';
import 'services/attestations_service.dart';
import 'services/reports_access_service.dart';
import 'services/reports_service.dart';
import 'viewmodels/attestations_viewmodel.dart';
import 'viewmodels/report_viewmodel.dart';
import 'viewmodels/reports_access_viewmodel.dart';
import 'viewmodels/reports_board_viewmodel.dart';
import 'viewmodels/reports_list_viewmodel.dart';

List<SingleChildWidget> _shared(String organization) => [
  Provider(create: (c) => ReportsService(c.read<ApiClient>())),
  Provider(create: (c) => ReportsAccessService(c.read<ApiClient>())),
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
    create: (_) =>
        ListDisplayController<ManagementReport>(reportsDisplay)..load(),
  ),
];

List<SingleChildWidget> reportDetailProviders(String organization, String id) =>
    [
      ..._shared(organization),
      ChangeNotifierProvider(
        create: (c) =>
            ReportViewModel(c.read<ReportsService>(), organization, id)..load(),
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
