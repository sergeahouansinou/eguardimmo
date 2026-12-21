import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../models/inspection.dart';
import '../models/inspection_detail.dart';
import '../services/agency_inspections_service.dart';
import '../viewmodels/inspection_detail_viewmodel.dart';
import '../widgets/inspection_compare_tab.dart';
import '../widgets/inspection_documents.dart';
import '../widgets/inspection_flows.dart';
import '../widgets/inspection_overview.dart';
import '../widgets/inspection_remarks_tab.dart';

class const InspectionDetailScreen({
  super.key,
  required final String organization,
  final int initialTab = 0,
}) extends StatefulWidget {
  static const overviewTab = 0;
  static const remarksTab = 1;
  static const compareTab = 2;

  @override
  State<InspectionDetailScreen> createState() => _InspectionDetailScreenState();
}

class _InspectionDetailScreenState()
    extends State<InspectionDetailScreen>
    with WriteReporting<InspectionDetailScreen> {
  late int _tab = widget.initialTab.clamp(0, InspectionDetailScreen.compareTab);

  InspectionDocuments _documents(String id) => InspectionDocuments(
    service: context.read<AgencyInspectionsService>(),
    organization: widget.organization,
    id: id,
    title: 'État des lieux',
  );

  Future<void> _share(String id) async {
    setState(() => writeError = null);
    final failure = await _documents(id).share(context);
    if (mounted && failure != null) setState(() => writeError = failure);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InspectionDetailViewModel>();
    final detail = viewModel.state.dataOrNull;
    final flows = InspectionFlows(viewModel, report);
    final service = context.read<AgencyInspectionsService>();
    final busy = viewModel.busy || viewModel.state.isLoading;
    return SubPageScaffold(
      title: 'État des lieux',
      fallbackRoute: RouteName.agencyInspections,
      bottom: detail == null
          ? null
          : UnderlineTabs(
              labels: [
                'Fiche',
                detail.openRemarks == 0
                    ? 'Remarques'
                    : 'Remarques (${detail.openRemarks})',
                'Comparaison',
              ],
              selectedIndex: _tab,
              onChanged: (index) => setState(() => _tab = index),
            ),
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<InspectionDetail>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, detail) {
            final inspection = detail.inspection;
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                if (writeError case final message?) ...[
                  InlineMessage(message: message),
                  const SizedBox(height: AppSpacing.md),
                ],
                switch (_tab) {
                  InspectionDetailScreen.remarksTab => InspectionRemarksTab(
                    remarks: detail.remarks,
                    published: inspection.isPublished,
                    busy: busy,
                    loadPhoto: (fileId) =>
                        service.remarkPhoto(widget.organization, fileId),
                    onAnswer: (remark) => flows.answer(context, remark),
                  ),
                  InspectionDetailScreen.compareTab => InspectionCompareTab(
                    detail: detail,
                    onOpenDocument: (target) =>
                        _documents(target.id).open(context),
                    onDeclareConformity:
                        inspection.kind == InspectionKind.exit &&
                            inspection.isDraft &&
                            inspection.exitMatchesEntry == null
                        ? () => flows.edit(context, inspection)
                        : null,
                  ),
                  _ => InspectionOverview(
                    detail: detail,
                    busy: busy,
                    onOpenDocument: () =>
                        _documents(inspection.id).open(context),
                    onShareDocument: () => _share(inspection.id),
                    onEdit: () => flows.edit(context, inspection),
                    onPublish: () => flows.publish(context, inspection),
                  ),
                },
              ],
            );
          },
        ),
      ),
    );
  }
}
