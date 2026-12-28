import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/report_summary.dart';
import '../viewmodels/report_filters.dart';
import '../viewmodels/report_list_viewmodel.dart';
import '../viewmodels/report_pdf_viewmodel.dart';
import '../widgets/finance_kit.dart';
import '../widgets/report_card.dart';
import '../widgets/report_filter_sheet.dart';

/// Écran 201 : relevés de gestion publiés par l'agence.
class const ReportsScreen({super.key}) extends StatefulWidget {
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState() extends State<ReportsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _download(
    ReportsViewModel viewModel,
    ReportPdfViewModel pdf,
    ReportSummary report,
    Rect? origin,
  ) async {
    final outcome = await pdf.download(
      report.id,
      report.number,
      origin: origin,
    );
    if (!mounted) return;
    final error = outcome.error;
    if (error != null) {
      showHomeToast(context, error, warning: true);
    } else if (outcome.shared) {
      showHomeToast(context, 'Relevé téléchargé en PDF');
    }
  }

  void _open(ReportSummary report) => RouterManager.go(
    Navigator.of(context),
    RouteName.ownerStatementDetail,
    arguments: ResourceArgs(report.id),
  );

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReportsViewModel>();
    final pdf = context.watch<ReportPdfViewModel>();
    final hasReports = viewModel.state.dataOrNull?.isNotEmpty ?? false;
    return SpaceRoot(
      subtitle: 'Espace propriétaire',
      title: 'Relevés',
      titleAction: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusSelect<ReportStatusFilter>(
            label: 'Filtrer par statut',
            selected: viewModel.status,
            neutral: ReportStatusFilter.all,
            onSelected: viewModel.setStatus,
            options: [
              for (final filter in ReportStatusFilter.values)
                StatusOption(
                  value: filter,
                  label: filter.label,
                  count: viewModel.countOf(filter),
                ),
            ],
          ),
          Badge(
            isLabelVisible: viewModel.hasActiveFilter,
            smallSize: 8,
            backgroundColor: HomeColors.accent,
            child: SpIconButton(
              icon: HomeIcons.filter,
              label: 'Filtres',
              onPressed: () => showReportFilters(context, viewModel),
            ),
          ),
        ],
      ),
      pinned: [
        if (hasReports)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
            child: SpSearch(
              controller: _search,
              hint: 'Rechercher un mois ou un numéro…',
              label: 'Rechercher un relevé',
              onChanged: viewModel.setQuery,
            ),
          ),
      ],
      body: AsyncBody<List<ReportSummary>>(
        skeleton: SkeletonKind.list,
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (items) => items.isEmpty,
        emptyTitle: 'Aucun relevé',
        emptyMessage: 'L’agence n’a pas encore publié de relevé de gestion.',
        builder: (context, all) {
          final totals = viewModel.yearTotals;
          final visible = viewModel.visible;
          return SpScroll(
            top: 0,
            gap: 12,
            onRefresh: viewModel.load,
            children: [
              if (totals != null)
                KpiGrid(
                  items: [
                    KpiItem(
                      label: 'Net reversé ${totals.year}',
                      value: totals.net.text,
                      color: SpColors.okDark,
                    ),
                    KpiItem(
                      label: 'Honoraires ${totals.year}',
                      value: totals.fees.text,
                    ),
                  ],
                ),
              if (visible.isEmpty)
                const SpEmpty(
                  icon: FinanceIcons.emptyReports,
                  title: 'Aucun relevé trouvé',
                  message: 'Modifiez votre recherche ou vos filtres.',
                )
              else
                RegGroup(
                  children: [
                    for (final report in visible)
                      ReportCard(
                        key: ValueKey(report.id),
                        report: report,
                        replacedBy: viewModel.replacementOf(report),
                        busy: pdf.isBusy(report.id),
                        onOpen: () => _open(report),
                        onDownload: (origin) =>
                            _download(viewModel, pdf, report, origin),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
