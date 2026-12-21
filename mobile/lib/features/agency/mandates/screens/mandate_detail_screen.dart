import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../models/mandate_detail.dart';
import '../models/mandate_options.dart';
import '../services/mandate_files_service.dart';
import '../services/mandates_reporting_service.dart';
import '../viewmodels/mandants_viewmodels.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import '../viewmodels/mandate_viewmodel.dart';
import '../viewmodels/mandates_list_viewmodel.dart';
import '../widgets/mandate_actions.dart';
import '../widgets/mandate_documents_section.dart';
import '../widgets/mandate_flows.dart';
import '../widgets/mandate_history_section.dart';
import '../widgets/mandate_sections.dart';
import '../widgets/mandate_units_section.dart';

class const MandateDetailScreen({
  super.key,
  required final String organization,
  required final String id,
}) extends StatefulWidget {
  @override
  State<MandateDetailScreen> createState() => _MandateDetailScreenState();
}

class _MandateDetailScreenState()
    extends State<MandateDetailScreen>
    with WriteReporting<MandateDetailScreen> {
  void _reloadParts() {
    unawaited(context.read<MandateEndRequestViewModel>().load());
    unawaited(context.read<MandateDocumentsViewModel>().load());
    unawaited(context.read<MandateOverviewViewModel>().load());
  }

  Future<void> _reloadAll() => Future.wait([
    context.read<MandateViewModel>().load(),
    context.read<MandateEndRequestViewModel>().load(),
    context.read<MandateDocumentsViewModel>().load(),
    context.read<MandateOverviewViewModel>().load(),
    context.read<MandatesAccessViewModel>().load(),
  ]);

  Future<void> _edit() async {
    final saved = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyMandateNew,
      arguments: ResourceArgs(widget.id),
    );
    if (saved == true && mounted) await _reloadAll();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MandateViewModel>();
    final endRequest = context.watch<MandateEndRequestViewModel>();
    final documents = context.watch<MandateDocumentsViewModel>();
    final overview = context.watch<MandateOverviewViewModel>();
    final access = context.watch<MandatesAccessViewModel>();
    final reporting = context.read<MandatesReportingService>();
    final flows = MandateFlows(
      mandate: viewModel,
      endRequest: endRequest,
      documents: documents,
      files: context.read<MandateFilesViewModel>(),
      filesService: context.read<MandateFilesService>(),
      units: context.read<SearchOptionsViewModel<UnitOption>>(),
      preview: (notice, effective) => TerminationPreviewViewModel(
        reporting,
        widget.organization,
        widget.id,
        noticeGivenOn: notice,
        effectiveOn: effective,
      ),
      organization: widget.organization,
      report: report,
      onWritten: _reloadParts,
    );
    final rights = access.state.dataOrNull;
    return SubPageScaffold(
      title: 'Mandat',
      fallbackRoute: RouteName.agencyMandatesHome,
      body: RefreshIndicator(
        onRefresh: _reloadAll,
        child: AsyncBody<MandateDetail>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, detail) {
            final mandate = detail.summary;
            final busy =
                viewModel.busy ||
                viewModel.state.isLoading ||
                endRequest.busy ||
                documents.busy;
            final canWrite = rights?.write ?? false;
            final fileNames = overview.state.dataOrNull?.fileNames ?? const {};
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.md,
                  children: [
                    MandateSummaryCard(
                      detail: detail,
                      onOpenMandant: () => Navigator.pushNamed<Object?>(
                        context,
                        RouteName.agencyMandants,
                        arguments: ResourceArgs(mandate.mandant.id),
                      ),
                    ),
                    if (writeError case final message?)
                      InlineMessage(message: message),
                    if (rights != null && !canWrite)
                      const InlineMessage(
                        tone: PillTone.info,
                        message: 'Lecture seule : votre rôle ne permet pas de modifier les mandats.',
                      ),
                    if (endRequest.state.dataOrNull case final request?)
                      EndRequestNotice(
                        request: request,
                        canDismiss: canWrite && !mandate.isArchived,
                        busy: busy,
                        onDismiss: () => flows.dismissEndRequest(context),
                      ),
                    if (canWrite)
                      MandateActionButtons(
                        detail: detail,
                        busy: busy,
                        onActivate: () => flows.activate(context),
                        onEdit: _edit,
                        onSuspend: () => flows.suspend(context),
                        onResume: () => flows.resume(context),
                        onRenew: () => flows.renew(context, detail),
                        onTerminate: () => flows.terminate(context),
                        onArchive: () => flows.archive(context),
                        onRestore: () => flows.restore(context),
                      ),
                    ConditionsSection(detail: detail),
                    FeesSection(
                      detail: detail,
                      trailing:
                          canWrite &&
                              mandate.status.isRunning &&
                              !mandate.isArchived &&
                              mandate.terms != null
                          ? TextButton(
                              onPressed: busy
                                  ? null
                                  : () => flows.amend(
                                      context,
                                      mandate.terms!,
                                      mandate.currency,
                                    ),
                              child: const Text('Avenant'),
                            )
                          : null,
                    ),
                    MandateUnitsSection(
                      mandate: mandate,
                      overview: overview.state.dataOrNull,
                      canWrite: canWrite,
                      busy: busy,
                      onAdd: () => flows.addUnit(context),
                      onRemove: (line) => flows.removeUnit(context, line),
                      onEnd: (line) =>
                          flows.endUnit(context, line, mandate.endDate),
                    ),
                    MandateDocumentsSection(
                      state: documents.state,
                      fileNames: fileNames,
                      canShare:
                          (rights?.documents ?? false) && !mandate.isArchived,
                      busy: busy,
                      onRetry: documents.load,
                      onShare: () => flows.share(context),
                      onOpen: (document) => flows.open(
                        context,
                        document.storedFileId,
                        fileNames[document.storedFileId] ?? document.kind.label,
                      ),
                      onUnshare: (document) => flows.unshare(context, document),
                    ),
                    if (detail.termination case final termination?)
                      TerminationSection(termination: termination),
                    MandateHistorySection(
                      state: overview.state,
                      onRetry: overview.load,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
