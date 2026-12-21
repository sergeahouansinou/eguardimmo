import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/refresh_failure_banner.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../models/report_detail.dart';
import '../models/reports_access.dart';
import '../services/reports_service.dart';
import '../viewmodels/report_viewmodel.dart';
import '../viewmodels/reports_access_viewmodel.dart';
import '../widgets/report_actions.dart';
import '../widgets/report_flows.dart';
import '../widgets/report_lines_card.dart';
import '../widgets/report_summary_cards.dart';

class const ReportScreen({super.key, required final String organization})
    extends StatefulWidget {
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState()
    extends State<ReportScreen>
    with WriteReporting<ReportScreen> {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReportViewModel>();
    final access = context.watch<ReportsAccessViewModel>();
    final flows = ReportFlows(
      viewModel: viewModel,
      service: context.read<ReportsService>(),
      organization: widget.organization,
      report: report,
    );
    return SubPageScaffold(
      title: 'Compte rendu',
      fallbackRoute: RouteName.agencyReportsHome,
      body: RefreshIndicator(
        onRefresh: () => Future.wait([viewModel.load(), access.load()]),
        child: AsyncBody<ReportDetail>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, detail) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: [
                  ReportHeaderCard(report: detail.report),
                  _AccessNotice(access: access),
                  if (writeError case final message?)
                    InlineMessage(message: message),
                  if (access.state.dataOrNull case final granted?)
                    ReportActions(
                      detail: detail,
                      access: granted,
                      flows: flows,
                      disabled: viewModel.busy || viewModel.state.isLoading,
                    )
                  else
                    ReportActions(
                      detail: detail,
                      access: ReportsAccess.readOnly,
                      flows: flows,
                      disabled: true,
                    ),
                  ReportFactsCard(report: detail.report),
                  ReportLinesCard(detail: detail),
                  ReportScopeCards(detail: detail),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _AccessNotice({required final ReportsAccessViewModel access})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = access.state;
    final ReportsAccess? data = state.dataOrNull;
    return switch ((data, state)) {
      (ReportsAccess(prepare: false), _) => const InlineMessage(
        message: 'Lecture seule : votre rôle ne permet pas de modifier les comptes rendus.',
        tone: PillTone.info,
      ),
      (null, Failed<ReportsAccess>(:final message)) => RefreshFailureBanner(
        message: 'Droits indisponibles : $message',
        onRetry: access.load,
        padding: EdgeInsets.zero,
      ),
      _ => const SizedBox.shrink(),
    };
  }
}
