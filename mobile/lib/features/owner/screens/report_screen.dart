import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../models/report_detail.dart';
import '../viewmodels/report_pdf_viewmodel.dart';
import '../viewmodels/report_viewmodel.dart';
import '../widgets/finance_kit.dart';
import '../widgets/report_header.dart';
import '../widgets/report_tabs.dart';

enum _Tab(final String label) {
  units('Par bien'),
  movements('Mouvements'),
  receipts('Quittances'),
}

/// Écran 202 : fiche d'un relevé de gestion.
class const ReportScreen({super.key}) extends StatefulWidget {
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState() extends State<ReportScreen> {
  _Tab _tab = _Tab.units;

  Future<void> _download(
    ReportPdfViewModel pdf,
    ReportDetail report,
    Rect? origin,
  ) async {
    final summary = report.summary;
    final outcome = await pdf.download(
      summary.id,
      summary.number,
      origin: origin,
    );
    if (!mounted) return;
    final error = outcome.error;
    if (error != null) {
      showHomeToast(context, error, warning: true);
    } else if (outcome.shared) {
      showHomeToast(context, 'Relevé ${summary.number} téléchargé');
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReportViewModel>();
    final pdf = context.watch<ReportPdfViewModel>();
    return SpaceDetail(
      title: 'Relevé',
      body: AsyncBody<ReportDetail>(
        skeleton: SkeletonKind.detail,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, report) => SpScroll(
          gap: 12,
          onRefresh: viewModel.load,
          children: [
            Builder(
              builder: (context) => ReportHeader(
                report: report,
                busy: pdf.isBusy(report.summary.id),
                onDownload: () => _download(pdf, report, originOf(context)),
              ),
            ),
            const FinanceHead(title: 'Synthèse'),
            ReportSynthesis(report: report),
            SpSegments<_Tab>(
              label: 'Détail du relevé',
              selected: _tab,
              onSelected: (value) => setState(() => _tab = value),
              options: [for (final tab in _Tab.values) (tab, tab.label)],
            ),
            switch (_tab) {
              _Tab.units => ReportUnitsTab(report: report),
              _Tab.movements => ReportMovementsTab(report: report),
              _Tab.receipts => ReportReceiptsTab(report: report),
            },
          ],
        ),
      ),
    );
  }
}
