import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/services/file_sharer.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/utils/formatters.dart';
import '../../org_ui/ag_async.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_chips.dart';
import '../../org_ui/ag_dock.dart';
import '../../org_ui/ag_empty.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_file_icons.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_pill_button.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/finance_models.dart';
import '../models/hub_period.dart';
import '../models/report_detail.dart';
import '../models/report_enums.dart';
import '../models/report_exports.dart';
import '../models/report_figures.dart';
import '../models/report_kind.dart';
import '../models/reports_access.dart';
import '../services/analytics_service.dart';
import '../services/reports_service.dart';
import '../viewmodels/finance_viewmodels.dart';
import '../viewmodels/report_viewmodel.dart';
import '../viewmodels/reports_access_viewmodel.dart';
import '../widgets/report_export_sheet.dart';
import '../widgets/report_figures_view.dart';
import '../widgets/report_flows.dart';
import '../widgets/report_secondary_actions.dart';
import 'reports_home_screen.dart';

class const ReportScreen({
  super.key,
  required final String organization,
  required final ReportKind kind,
  final HubPeriod period = HubPeriod.year,
  final String? reportId,
}) extends StatefulWidget {
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState() extends State<ReportScreen> {
  late ReportKind _kind = widget.kind;
  late HubPeriod _period = widget.period;
  ReportViewModel? _report;

  @override
  void initState() {
    super.initState();
    if (_kind == ReportKind.managementReport) _report = _newReport();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _activate();
    });
  }

  @override
  void dispose() {
    _report?.dispose();
    super.dispose();
  }

  ReportViewModel? _newReport() {
    final id = widget.reportId;
    if (id == null) return null;
    return ReportViewModel(
      context.read<ReportsService>(),
      widget.organization,
      id,
    )..load();
  }

  void _activate() {
    switch (_kind) {
      case ReportKind.revenue:
        unawaited(context.read<RevenueViewModel>().show(_period));
      case ReportKind.occupancy:
        unawaited(context.read<OccupancyViewModel>().show(_period));
      case ReportKind.aging:
        unawaited(context.read<FinanceAgingViewModel>().ensureLoaded());
      case ReportKind.managementReport:
        if (_report != null) break;
        final created = _newReport();
        if (created != null) setState(() => _report = created);
    }
  }

  void _pickKind(ReportKind kind) {
    setState(() => _kind = kind);
    _activate();
  }

  void _pickPeriod(HubPeriod period) {
    setState(() => _period = period);
    unawaited(context.read<RevenueViewModel>().show(period));
    unawaited(context.read<OccupancyViewModel>().show(period));
  }

  Future<bool> _reporter(
    Future<WriteResult> Function() action,
    String success,
  ) async {
    final result = await action();
    if (!mounted) return false;
    switch (result) {
      case WriteDone():
        agToast(context, success);
        return true;
      case WriteRefused(:final message):
        agToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
    return false;
  }

  ReportExports _exports() => ReportExports(
    analytics: context.read<AnalyticsService>(),
    reports: context.read<ReportsService>(),
    sharer: context.read<FileSharer>(),
    clock: context.read<AppClock>(),
    organization: widget.organization,
  );

  List<ExportChoice> _choices(ReportDetail? detail) {
    final exports = _exports();
    ExportChoice unavailable(String label, String message) => ExportChoice(
      label: label,
      icon: AgFileIcons.csv,
      run: () async => ExportOutcome(failure: message),
    );
    return switch (_kind) {
      ReportKind.revenue => [
        ExportChoice(
          label: 'Loyers et dépenses (CSV)',
          icon: AgFileIcons.csv,
          run: () => exports.revenueCsv(_period),
        ),
      ],
      ReportKind.aging => [
        unavailable('Balance âgée (CSV)', ReportExports.agingUnavailable),
      ],
      ReportKind.occupancy => [
        unavailable(
          'Taux d’occupation (CSV)',
          ReportExports.occupancyUnavailable,
        ),
      ],
      ReportKind.managementReport => [
        ExportChoice(
          label: 'Compte rendu (PDF)',
          icon: AgFileIcons.pdf,
          run: () async {
            final report = detail?.report;
            if (report == null || report.status == ReportStatus.draft) {
              return const ExportOutcome(failure: ReportExports.noDocument);
            }
            return exports.managementPdf(
              report.id,
              '${report.number ?? 'projet-compte-rendu'}.pdf',
            );
          },
        ),
        ExportChoice(
          label: 'Lignes du compte rendu (CSV)',
          icon: AgFileIcons.csv,
          run: () async {
            final report = detail?.report;
            if (report == null || report.status == ReportStatus.draft) {
              return const ExportOutcome(failure: ReportExports.noDocument);
            }
            return exports.managementCsv(
              report.id,
              '${report.number ?? 'projet-compte-rendu'}-lignes.csv',
            );
          },
        ),
        unavailable(
          'Relevé du compte propriétaire (CSV)',
          ReportExports.statementUnavailable,
        ),
      ],
    };
  }

  Future<void> _export(ReportDetail? detail) => showReportExportSheet(
    context,
    title: 'Exporter ce rapport',
    choices: _choices(detail),
  );

  Widget _periodControl() => AgSegments<HubPeriod>(
    semanticLabel: 'Période du rapport',
    options: [for (final item in HubPeriod.values) (item, item.label)],
    selected: _period,
    onSelected: _pickPeriod,
  );

  Widget _figures<T>(
    LoadState<T> state,
    VoidCallback retry,
    ReportFigures Function(T data) build, {
    Widget? periodControl,
    List<Widget> notes = const [],
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AgLayout.gap,
    children: [
      if (periodControl != null && state.dataOrNull == null) periodControl,
      AgAsync<T>(
        state: state,
        onRetry: retry,
        builder: (_, data) => ReportFiguresView(
          figures: build(data),
          periodControl: periodControl,
          notes: notes,
        ),
      ),
    ],
  );

  Widget _managementBody(
    ReportDetail? detail,
    ReportFlows? flows,
    ReportsAccess access,
  ) {
    final report = _report;
    if (report == null || flows == null) {
      return const AgEmpty(
        title: 'Aucun compte rendu',
        message: 'Ouvrez un compte rendu depuis la liste des rapports pour le consulter ici.',
      );
    }
    final busy = report.busy || report.state.isLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AgLayout.gap,
      children: [
        _figures<ReportDetail>(
          report.state,
          report.load,
          ReportFigureBuilder.managementReport,
          notes: [
            if (access.role.isNotEmpty && !access.prepare)
              const AgNote(
                text: 'Lecture seule : votre rôle ne permet pas de modifier les comptes rendus.',
              ),
            if (detail case final loaded? when loaded.report.isScheduled)
              AgNote(
                text:
                    'Publication programmée le ${Formatters.dateTime(loaded.report.scheduledFor!.toLocal())}.',
                icon: AgFileIcons.calendar,
              ),
            if (detail?.report.rectificationReason case final reason?)
              AgNote(text: 'Rectificatif : $reason'),
          ],
        ),
        if (detail != null)
          ReportSecondaryActions(
            detail: detail,
            access: access,
            flows: flows,
            disabled: busy,
          ),
      ],
    );
  }

  Widget _dock(ReportDetail? detail, ReportsAccess access, ReportFlows? flows) {
    final export = AgTextButton(
      label: 'Exporter',
      icon: AgFileIcons.download,
      onPressed: () => _export(detail),
    );
    final report = detail?.report;
    if (_kind != ReportKind.managementReport ||
        report == null ||
        flows == null) {
      return AgPillButton(
        label: 'Exporter',
        icon: AgFileIcons.download,
        onPressed: () => _export(detail),
      );
    }
    final busy = _report?.busy ?? false;
    final primary = switch (report.status) {
      ReportStatus.draft when access.prepare => AgButton(
        label: 'Générer',
        icon: AgIcons.toastCheck,
        busy: busy,
        onPressed: () => flows.generate(context),
      ),
      ReportStatus.generated when access.publish => AgButton(
        label: 'Publier',
        icon: AgIcons.toastCheck,
        busy: busy,
        onPressed: () => flows.publish(context),
      ),
      ReportStatus.published => const AgButton(
        label: 'Publié',
        icon: AgIcons.toastCheck,
        onPressed: null,
      ),
      _ => null,
    };
    if (primary == null) {
      return AgPillButton(
        label: 'Exporter',
        icon: AgFileIcons.download,
        onPressed: () => _export(detail),
      );
    }
    return AgDock(primary: primary, leading: [export]);
  }

  @override
  Widget build(BuildContext context) {
    final access =
        context.watch<ReportsAccessViewModel>().state.dataOrNull ??
        ReportsAccess.readOnly;
    final revenue = context.watch<RevenueViewModel>();
    final occupancy = context.watch<OccupancyViewModel>();
    final aging = context.watch<FinanceAgingViewModel>();
    return ListenableBuilder(
      listenable: Listenable.merge([?_report]),
      builder: (context, _) {
        final report = _report;
        final detail = report?.state.dataOrNull;
        final flows = report == null
            ? null
            : ReportFlows(
                viewModel: report,
                service: context.read<ReportsService>(),
                organization: widget.organization,
                report: _reporter,
              );
        return AgPage(
          title: 'Rapport',
          actions: [
            AgIconButton(
              icon: AgFileIcons.download,
              label: 'Exporter',
              onPressed: () => _export(detail),
            ),
          ],
          dock: _dock(detail, access, flows),
          children: [
            AgChipRow(
              chips: [
                for (final kind in ReportKind.values)
                  AgChip(
                    label: kind.label,
                    selected: _kind == kind,
                    onTap: () => _pickKind(kind),
                  ),
              ],
            ),
            switch (_kind) {
              ReportKind.revenue => _figures<FinanceRevenueExpenses>(
                revenue.state,
                revenue.load,
                ReportFigureBuilder.revenue,
                periodControl: _periodControl(),
              ),
              ReportKind.occupancy => _figures<FinanceOccupancy>(
                occupancy.state,
                occupancy.load,
                ReportFigureBuilder.occupancy,
                periodControl: _periodControl(),
              ),
              ReportKind.aging => _figures<FinanceAging>(
                aging.state,
                aging.load,
                ReportFigureBuilder.aging,
              ),
              ReportKind.managementReport => _managementBody(
                detail,
                flows,
                access,
              ),
            },
          ],
        );
      },
    );
  }
}
