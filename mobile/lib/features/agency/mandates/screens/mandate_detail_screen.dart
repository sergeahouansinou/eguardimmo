import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_dock.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_style.dart';
import '../models/mandate.dart';
import '../models/mandate_detail.dart';
import '../models/mandate_documents.dart';
import '../models/mandate_file_rows.dart';
import '../models/mandate_options.dart';
import '../models/mandate_overview.dart';
import '../services/mandate_files_service.dart';
import '../services/mandates_reporting_service.dart';
import '../viewmodels/mandants_viewmodels.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import '../viewmodels/mandate_viewmodel.dart';
import '../viewmodels/mandates_list_viewmodel.dart';
import '../widgets/conditions_tab.dart';
import '../widgets/detail_summary.dart';
import '../widgets/documents_tab.dart';
import '../widgets/history_tab.dart';
import '../widgets/mandate_flows.dart';
import '../widgets/mandate_tabs.dart';
import '../widgets/units_tab.dart';

const _tabs = ['Conditions', 'Logements', 'Documents', 'Historique'];

class const MandateDetailScreen({
  super.key,
  required final String organization,
  required final String id,
}) extends StatefulWidget {
  @override
  State<MandateDetailScreen> createState() => _MandateDetailScreenState();
}

class _MandateDetailScreenState() extends State<MandateDetailScreen> {
  int _tab = 0;

  Future<void> _reloadAll() async {
    await Future.wait<void>([
      context.read<MandateViewModel>().load(),
      context.read<MandateEndRequestViewModel>().load(),
      context.read<MandateDocumentsViewModel>().load(),
      context.read<MandateOverviewViewModel>().load(),
      context.read<MandateFilesViewModel>().load(),
      context.read<MandatesAccessViewModel>().load(),
    ]);
  }

  void _reloadParts() {
    unawaited(context.read<MandateEndRequestViewModel>().load());
    unawaited(context.read<MandateDocumentsViewModel>().load());
    unawaited(context.read<MandateOverviewViewModel>().load());
    unawaited(context.read<MandateFilesViewModel>().load());
  }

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
    final files = context.watch<MandateFilesViewModel>();
    final access = context.watch<MandatesAccessViewModel>();
    final reporting = context.read<MandatesReportingService>();
    final flows = MandateFlows(
      mandate: viewModel,
      endRequest: endRequest,
      documents: documents,
      files: files,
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
      onWritten: _reloadParts,
    );
    final rights = access.state.dataOrNull;
    final canWrite = rights?.write ?? false;
    final detail = viewModel.state.dataOrNull;
    final showDock =
        _tab == 2 &&
        detail != null &&
        canWrite &&
        (rights?.documents ?? false) &&
        !detail.summary.isArchived;
    return KitScreen(
      title: 'Mandat',
      dock: showDock
          ? KitDock(
              left: KitDockAction(
                label: 'Ajouter un document',
                icon: KitIcons.plus,
                onPressed: files.uploading
                    ? null
                    : () => flows.addDocument(context),
              ),
            )
          : null,
      body: AsyncBody<MandateDetail>(
        state: viewModel.state,
        skeleton: SkeletonKind.detail,
        onRetry: viewModel.load,
        builder: (context, detail) {
          final mandate = detail.summary;
          final busy = viewModel.busy || endRequest.busy || documents.busy;
          final request = endRequest.state.dataOrNull;
          final pending = request != null && request.isPending;
          final termination = detail.termination;
          final gestures = MandateGestures(
            amend: () => flows.amend(context, mandate),
            renew: () => flows.renew(context, detail),
            toggleSuspend: () => mandate.status.name == 'suspended'
                ? flows.resume(context)
                : flows.suspend(context),
            end: () => flows.terminate(context, detail),
            activate: () => flows.activate(context),
            editDraft: _edit,
            archive: () => flows.archive(context),
            restore: () => flows.restore(context),
          );
          final fileRows = _fileRows(
            overview.state,
            files.state,
            documents.state,
          );
          return KitList(
            onRefresh: _reloadAll,
            children: [
              MandateSummary(
                detail: detail,
                endsOn: termination?.effectiveOn,
                onOpenMandant: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyMandants,
                  arguments: ResourceArgs(mandate.mandant.id),
                ),
              ),
              if (pending)
                EndRequestCard(
                  request: request,
                  canAct: canWrite && !mandate.isArchived,
                  busy: busy,
                  onDismiss: () => flows.dismissEndRequest(context),
                  onEnd: () => flows.terminate(context, detail),
                ),
              if (termination != null) EndedCard(termination: termination),
              MandateTabs(
                labels: _tabs,
                selected: _tab,
                onSelected: (index) => setState(() => _tab = index),
              ),
              ...switch (_tab) {
                0 => conditionsChildren(
                  detail,
                  gestures: gestures,
                  canWrite: canWrite,
                ),
                1 => unitsChildren(
                  mandate,
                  overview: overview.state.dataOrNull,
                  actionFor: (line) => _unitAction(
                    flows,
                    mandate,
                    line,
                    canWrite: canWrite && !busy,
                  ),
                  onAdd: canWrite && !mandate.isArchived && !busy
                      ? () => flows.addUnit(context)
                      : null,
                ),
                2 => documentsChildren(
                  state: fileRows,
                  canShare: (rights?.documents ?? false) && !mandate.isArchived,
                  busy: busy,
                  onToggle: (row) => flows.toggleShare(context, row),
                  onOpen: (row) => flows.open(context, row.fileId, row.name),
                  onRetry: () => unawaited(_reloadAll()),
                ),
                _ => historyChildren(
                  detail,
                  overview: overview.state,
                  onRetry: overview.load,
                ),
              },
            ],
          );
        },
      ),
    );
  }

  LoadState<List<MandateFileRow>> _fileRows(
    LoadState<MandateOverview> overview,
    LoadState<List<LibraryFile>> library,
    LoadState<List<MandateDocument>> shares,
  ) {
    final overviewData = overview.dataOrNull?.documents;
    final libraryData = library.dataOrNull;
    final sharesData = shares.dataOrNull;
    if (overviewData == null || libraryData == null || sharesData == null) {
      final failure = [
        if (overview case Failed<MandateOverview>(:final message)) message,
        if (library case Failed<List<LibraryFile>>(:final message)) message,
        if (shares case Failed<List<MandateDocument>>(:final message)) message,
      ];
      return failure.isEmpty
          ? const Loading<List<MandateFileRow>>()
          : Failed<List<MandateFileRow>>(failure.first);
    }
    return Loaded(
      MandateFileRow.build(
        overview: overviewData,
        library: libraryData,
        shares: sharesData,
      ),
    );
  }

  UnitAction? _unitAction(
    MandateFlows flows,
    Mandate mandate,
    MandateUnitLine line, {
    required bool canWrite,
  }) {
    if (!canWrite || mandate.isArchived || line.endDate != null) return null;
    if (mandate.status.name == 'terminated' ||
        mandate.status.name == 'expired') {
      return null;
    }
    final active = mandate.units.where((unit) => unit.endDate == null).length;
    final draft = mandate.status.name == 'draft';
    if (draft) {
      return (
        label: 'Retirer ce logement',
        onTap: () => flows.removeUnit(context, line),
      );
    }
    if (active <= 1) {
      return (label: 'Dernier logement : mettez fin au mandat', onTap: null);
    }
    return (
      label: 'Sortir ce logement du mandat',
      onTap: () => flows.exitUnit(context, line),
    );
  }
}
