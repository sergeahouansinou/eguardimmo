import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/state/load_state.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/refresh_failure_banner.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../../core/widgets/underline_tabs.dart';
import '../../../core/widgets/write_reporting.dart';
import '../maintenance/detail/flows/file_flows.dart';
import '../maintenance/detail/flows/invoice_flows.dart';
import '../maintenance/detail/flows/quote_flows.dart';
import '../maintenance/detail/flows/visit_flows.dart';
import '../maintenance/detail/services/intervention_work_service.dart';
import '../maintenance/detail/viewmodels/intervention_work_actions.dart';
import '../maintenance/detail/widgets/approvals_section.dart';
import '../maintenance/detail/widgets/files_tab.dart';
import '../maintenance/detail/widgets/invoices_tab.dart';
import '../maintenance/detail/widgets/quotes_tab.dart';
import '../maintenance/detail/widgets/summary_tab.dart';
import '../maintenance/detail/widgets/timeline_tab.dart';
import '../maintenance/detail/widgets/visits_tab.dart';
import '../models/agency_access.dart';
import '../models/intervention_detail.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../viewmodels/agency_intervention_viewmodel.dart';
import '../widgets/comment_form.dart';
import '../widgets/intervention_actions.dart';
import '../widgets/intervention_flows.dart';

const interventionTabLabels = [
  'Résumé',
  'Suivi',
  'Visites',
  'Devis',
  'Factures',
  'Fichiers',
];

class const InterventionDetailScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  @override
  State<InterventionDetailScreen> createState() =>
      _InterventionDetailScreenState();
}

class _InterventionDetailScreenState()
    extends State<InterventionDetailScreen>
    with WriteReporting<InterventionDetailScreen> {
  late int _tab = widget.initialTab.clamp(0, interventionTabLabels.length - 1);

  Future<void> _edit(AgencyInterventionViewModel viewModel) async {
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyInterventionEdit,
      arguments: ResourceArgs(viewModel.id),
    );
    if (mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AgencyInterventionViewModel>();
    final access = context.watch<AgencyAccessViewModel>();
    final work = InterventionWorkActions(
      viewModel,
      context.read<InterventionWorkService>(),
    );
    final flows = InterventionFlows(
      viewModel,
      context.read<AgencySuppliersViewModel>(),
      report,
      work,
    );
    final canWrite = access.state.dataOrNull?.maintenanceWrite ?? false;
    final disabled = viewModel.busy || viewModel.state.isLoading;
    return SubPageScaffold(
      title: 'Intervention',
      fallbackRoute: RouteName.agencyInterventions,
      bottom: UnderlineTabs(
        labels: interventionTabLabels,
        selectedIndex: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      body: Column(
        children: [
          if (writeError case final message?)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenGutter,
                AppSpacing.md,
                AppSpacing.screenGutter,
                0,
              ),
              child: SizedBox(
                width: double.infinity,
                child: InlineMessage(message: message),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => Future.wait([viewModel.load(), access.load()]),
              child: AsyncBody<InterventionDetail>(
                state: viewModel.state,
                onRetry: viewModel.load,
                builder: (context, detail) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.screenGutter),
                  children: [
                    _AccessNotice(access: access),
                    _tabBody(
                      detail,
                      viewModel,
                      flows,
                      work,
                      canWrite: canWrite,
                      disabled: disabled,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabBody(
    InterventionDetail detail,
    AgencyInterventionViewModel viewModel,
    InterventionFlows flows,
    InterventionWorkActions work, {
    required bool canWrite,
    required bool disabled,
  }) {
    final canAct = canWrite && !disabled;
    return switch (_tab) {
      0 => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SummaryHeader(detail: detail),
          if (canWrite)
            InterventionActionButtons(
              detail: detail,
              flows: flows,
              disabled: disabled,
              onEdit: () => _edit(viewModel),
            ),
          SummaryFacts(detail: detail),
        ],
      ),
      1 => TimelineTab(
        events: detail.events,
        commentForm: canWrite
            ? CommentForm(
                disabled: disabled,
                onSubmit: (command) => flows.comment(context, command),
              )
            : null,
      ),
      2 => VisitsTab(
        detail: detail,
        flows: VisitFlows(work, report),
        canAct: canAct,
      ),
      3 => QuotesTab(
        detail: detail,
        quoteFlows: QuoteFlows(work, report, viewModel.load, detail.id),
        canAct: canAct,
        onAccept: (quote) => flows.acceptQuote(context, quote),
        approvals: ApprovalsSection(
          detail: detail,
          canAct: canAct,
          onRecord: (approval) =>
              flows.recordDecision(context, detail, approval),
          onWithdraw: (approval) => flows.withdrawApproval(context, approval),
        ),
      ),
      4 => InvoicesTab(
        detail: detail,
        flows: InvoiceFlows(work, report, viewModel.load, detail.id),
        canAct: canAct,
      ),
      _ => FilesTab(
        organization: viewModel.organization,
        detail: detail,
        flows: FileFlows(work, report),
        canAct: canWrite,
        busy: disabled,
      ),
    };
  }
}

class const _AccessNotice({required final AgencyAccessViewModel access})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = access.state;
    final AgencyAccess? data = state.dataOrNull;
    final Widget? notice = switch ((data, state)) {
      (AgencyAccess(maintenanceWrite: false), _) => const InlineMessage(
        message: 'Lecture seule : votre rôle ne permet pas de modifier les interventions.',
        tone: PillTone.info,
      ),
      (null, Failed<AgencyAccess>(:final message)) => RefreshFailureBanner(
        message: 'Droits indisponibles : $message',
        onRetry: access.load,
        padding: EdgeInsets.zero,
      ),
      _ => null,
    };
    if (notice == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: notice,
    );
  }
}
