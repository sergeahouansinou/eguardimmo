import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../models/report_periods.dart';
import '../models/reports_access.dart';
import '../services/reports_service.dart';
import '../viewmodels/reports_access_viewmodel.dart';
import '../viewmodels/reports_board_viewmodel.dart';
import '../viewmodels/reports_list_viewmodel.dart';
import '../widgets/new_report_sheet.dart';
import '../widgets/register_panel.dart';
import '../widgets/reports_board_panel.dart';
import '../widgets/reports_list_panel.dart';

class const ReportsHomeScreen({super.key, required final String organization})
    extends StatefulWidget {
  @override
  State<ReportsHomeScreen> createState() => _ReportsHomeScreenState();
}

class _ReportsHomeScreenState() extends State<ReportsHomeScreen> {
  static const _tabs = ['Comptes rendus', 'À produire', 'Registres'];
  int _tab = 0;

  Future<void> _create({String? mandantId}) async {
    final board = context.read<ReportsBoardViewModel>();
    final clock = context.read<AppClock>();
    final period = ReportPeriods.validate(board.period, clock.now()) == null
        ? board.period
        : null;
    final created = await showNewReportSheet(
      context,
      service: context.read<ReportsService>(),
      organization: widget.organization,
      now: clock.now,
      period: period,
      mandantId: mandantId,
    );
    if (created != true || !mounted) return;
    await Future.wait([
      context.read<ReportsListViewModel>().load(),
      board.load(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final ReportsAccess? access = context
        .watch<ReportsAccessViewModel>()
        .state
        .dataOrNull;
    return SubPageScaffold(
      title: 'Rapports',
      fallbackRoute: RouteName.agencyHome,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconButton(
            icon: Icons.insights_outlined,
            tooltip: 'Analytique',
            onPressed: () => Navigator.pushNamed<Object?>(
              context,
              RouteName.agencyAnalytics,
            ),
          ),
          AppIconButton(
            icon: Icons.verified_outlined,
            tooltip: 'Attestations',
            onPressed: () => Navigator.pushNamed<Object?>(
              context,
              RouteName.agencyAttestations,
            ),
          ),
          if (access?.prepare ?? false)
            AppIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Nouveaux comptes rendus',
              onPressed: _create,
            ),
        ],
      ),
      bottom: UnderlineTabs(
        labels: _tabs,
        selectedIndex: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      body: switch (_tab) {
        0 => ReportsListPanel(onShowDue: () => setState(() => _tab = 1)),
        1 => ReportsBoardPanel(
          onProduce: (mandantId) => _create(mandantId: mandantId),
        ),
        _ => RegistersPanel(organization: widget.organization),
      },
    );
  }
}
