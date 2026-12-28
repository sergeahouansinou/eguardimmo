import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/services/file_sharer.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/state/load_state.dart';
import '../../forms/select_field.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_empty.dart';
import '../../org_ui/ag_file_icons.dart';
import '../../org_ui/ag_link_row.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/finance_models.dart';
import '../models/hub_period.dart';
import '../models/management_report.dart';
import '../models/report_enums.dart';
import '../models/report_exports.dart';
import '../models/report_figures.dart';
import '../models/report_format.dart';
import '../models/report_kind.dart';
import '../models/report_periods.dart';
import '../models/reports_access.dart';
import '../services/analytics_service.dart';
import '../services/reports_service.dart';
import '../viewmodels/finance_viewmodels.dart';
import '../viewmodels/period_figure_viewmodel.dart';
import '../viewmodels/reports_access_viewmodel.dart';
import '../viewmodels/reports_board_viewmodel.dart';
import '../viewmodels/reports_list_viewmodel.dart';
import '../widgets/hub_figure_row.dart';
import '../widgets/hub_period_card.dart';
import '../widgets/hub_report_rows.dart';
import '../widgets/new_report_sheet.dart';
import '../widgets/report_export_sheet.dart';
import 'reports_secondary_pages.dart';

typedef RevenueViewModel = PeriodFigureViewModel<FinanceRevenueExpenses>;
typedef OccupancyViewModel = PeriodFigureViewModel<FinanceOccupancy>;

class const ReportsHomeScreen({super.key, required final String organization})
    extends StatefulWidget {
  @override
  State<ReportsHomeScreen> createState() => _ReportsHomeScreenState();
}

class _ReportsHomeScreenState() extends State<ReportsHomeScreen> {
  static const _categories = ['Tous', 'Finances', 'Propriétaires'];

  HubPeriod _period = HubPeriod.month;
  int _category = 0;

  DateTime get _today => context.read<AppClock>().now();

  void _select(HubPeriod period) {
    setState(() => _period = period);
    unawaited(context.read<RevenueViewModel>().show(period));
    unawaited(context.read<OccupancyViewModel>().show(period));
  }

  void _open(ReportKind kind, {String? reportId}) =>
      Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyReport,
        arguments: FigureReportArgs(
          kind: kind,
          period: _period,
          reportId: reportId,
        ),
      );

  Future<void> _createDrafts(ReportsDue due) async {
    final list = context.read<ReportsListViewModel>();
    final result = await list.createDrafts(due);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        final failed = list.outcomes.where((o) => o.failed).toList();
        final created = list.outcomes.length - failed.length;
        final text = created == 1
            ? '1 brouillon créé'
            : '$created brouillons créés';
        agToast(
          context,
          failed.isEmpty
              ? text
              : '$text · ${failed.length} refusé${failed.length > 1 ? 's' : ''} : '
                    '${failed.first.errorDetail ?? 'le serveur a refusé la création'}',
          warning: failed.isNotEmpty,
        );
      case WriteRefused(:final message):
        agToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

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

  ManagementReport? _latestWithDocument(ReportsList? list) {
    for (final report in list?.reports ?? const <ManagementReport>[]) {
      if (report.status == ReportStatus.generated ||
          report.status == ReportStatus.published ||
          report.status == ReportStatus.superseded) {
        return report;
      }
    }
    return null;
  }

  Future<void> _export() {
    final exports = ReportExports(
      analytics: context.read<AnalyticsService>(),
      reports: context.read<ReportsService>(),
      sharer: context.read<FileSharer>(),
      clock: context.read<AppClock>(),
      organization: widget.organization,
    );
    final latest = _latestWithDocument(
      context.read<ReportsListViewModel>().state.dataOrNull,
    );
    return showReportExportSheet(
      context,
      title: 'Exporter les rapports',
      choices: [
        ExportChoice(
          label: 'Loyers et dépenses (CSV)',
          icon: AgFileIcons.csv,
          run: () => exports.revenueCsv(_period),
        ),
        ExportChoice(
          label: 'Compte rendu de gestion (PDF)',
          icon: AgFileIcons.pdf,
          run: () async => latest == null
              ? const ExportOutcome(failure: ReportExports.noReport)
              : exports.managementPdf(
                  latest.id,
                  '${latest.number ?? 'compte-rendu'}.pdf',
                ),
        ),
        ExportChoice(
          label: 'Relevé du compte propriétaire (CSV)',
          icon: AgFileIcons.csv,
          run: () async {
            if (latest == null) {
              return const ExportOutcome(failure: ReportExports.noReport);
            }
            return exports.mandantStatementCsv(
              latest.mandantId,
              latest.periodStart,
              latest.periodEnd,
            );
          },
        ),
      ],
    );
  }

  Widget _revenueRow(RevenueViewModel model, ReportsList? reports) {
    final state = model.state;
    final data = state.dataOrNull;
    return HubFigureRow(
      icon: AgFileIcons.revenue,
      title: 'Loyers et dépenses',
      subtitle: 'Revenus et dépenses',
      hint: 'Net sur la période',
      figure: data?.netBeforeFinancing.text,
      figureColor: AgC.ok,
      loading: data == null && state is! Failed<FinanceRevenueExpenses>,
      failure: data == null && state is Failed<FinanceRevenueExpenses>
          ? state.message
          : null,
      onTap: state is Failed<FinanceRevenueExpenses> && data == null
          ? model.load
          : () => _open(ReportKind.revenue),
    );
  }

  Widget _agingRow(FinanceAgingViewModel model) {
    final state = model.state;
    final data = state.dataOrNull;
    final failed = data == null && state is Failed<FinanceAging>;
    return HubFigureRow(
      icon: AgFileIcons.unpaid,
      tone: AgTone.error,
      title: 'Impayés',
      subtitle: 'Balance âgée',
      hint: data == null
          ? 'Locataires en retard'
          : '${data.count} ${data.count > 1 ? 'locataires' : 'locataire'} au '
                '${ReportFormat.dayMonth(data.asOf)}',
      figure: data?.total.text,
      figureColor: AgC.error,
      loading: data == null && !failed,
      failure: failed ? state.message : null,
      onTap: failed ? model.ensureLoaded : () => _open(ReportKind.aging),
    );
  }

  Widget _occupancyRow(OccupancyViewModel model) {
    final state = model.state;
    final data = state.dataOrNull;
    final failed = data == null && state is Failed<FinanceOccupancy>;
    final rate = data == null ? null : ReportFigureBuilder.averageRateBp(data);
    return HubFigureRow(
      icon: AgFileIcons.occupancy,
      title: 'Occupation',
      subtitle: data == null
          ? 'Lots suivis'
          : '${data.units.length} lots suivis',
      hint: 'Taux moyen',
      figure: data == null
          ? null
          : rate == null
          ? '—'
          : ReportFormat.percentBp(rate),
      loading: data == null && !failed,
      failure: failed ? state.message : null,
      onTap: failed ? model.load : () => _open(ReportKind.occupancy),
    );
  }

  Widget _managementRow(ReportsListViewModel model) {
    final state = model.state;
    final data = state.dataOrNull;
    final failed = data == null && state is Failed<ReportsList>;
    final toHandle = data == null
        ? 0
        : (data.due?.mandants.length ?? 0) +
              data.reports.where((r) => r.status.isEditable).length;
    return HubFigureRow(
      icon: AgFileIcons.managementReport,
      tone: AgTone.warn,
      title: 'Comptes rendus de gestion',
      subtitle: 'Par propriétaire',
      hint: '$toHandle à traiter',
      figure: data == null ? null : '${data.reports.length}',
      loading: data == null && !failed,
      failure: failed ? state.message : null,
      onTap: failed
          ? model.load
          : () => _open(
              ReportKind.managementReport,
              reportId: _latestWithDocument(data)?.id,
            ),
    );
  }

  List<AgLinkRow> _links(ReportsAccess? access) => [
    if (access?.prepare ?? false)
      AgLinkRow(
        icon: AgIcons.plus,
        label: 'Nouveau compte rendu',
        hint: 'Créer ou générer pour un mandant',
        onTap: _create,
      ),
    AgLinkRow(
      icon: AgFileIcons.managementReport,
      label: 'À produire par mandant',
      hint: 'Le mois, mandant par mandant',
      onTap: () => Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ChangeNotifierProvider.value(
            value: context.read<ReportsBoardViewModel>(),
            child: ReportsBoardPage(
              onProduce: (mandantId) => _create(mandantId: mandantId),
            ),
          ),
        ),
      ),
    ),
    AgLinkRow(
      icon: AgFileIcons.revenue,
      label: 'Analytique',
      hint: 'Chiffres par mandant et par immeuble',
      onTap: () =>
          Navigator.pushNamed<Object?>(context, RouteName.agencyAnalytics),
    ),
    AgLinkRow(
      icon: AgFileIcons.secure,
      label: 'Attestations',
      hint: 'Loyer, résidence',
      onTap: () =>
          Navigator.pushNamed<Object?>(context, RouteName.agencyAttestations),
    ),
    AgLinkRow(
      icon: AgFileIcons.file,
      label: 'Registres',
      hint: 'Contacts, assurances, préavis, documents',
      onTap: () => Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => RegistersPage(organization: widget.organization),
        ),
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final revenue = context.watch<RevenueViewModel>();
    final occupancy = context.watch<OccupancyViewModel>();
    final aging = context.watch<FinanceAgingViewModel>();
    final list = context.watch<ReportsListViewModel>();
    final access = context.watch<ReportsAccessViewModel>().state.dataOrNull;
    final reports = list.state.dataOrNull;
    final due = reports?.due;
    final showFinance = _category != 2;
    final showManagement = _category != 1;
    return AgPage(
      root: true,
      title: 'Rapports',
      actions: [
        AgIconButton(
          icon: AgFileIcons.download,
          label: 'Exporter',
          onPressed: _export,
        ),
      ],
      children: [
        HubPeriodCard(
          period: _period,
          label: _period.describe(_today),
          onSelected: _select,
        ),
        SelectField<int>(
          label: 'Catégorie',
          value: _category,
          onChanged: (i) => setState(() => _category = i!),
          options: [
            for (var i = 0; i < _categories.length; i++)
              SelectOption(value: i, label: _categories[i]),
          ],
        ),
        AgReg(
          padded: false,
          children: [
            if (showFinance) ...[
              _revenueRow(revenue, reports),
              _agingRow(aging),
              _occupancyRow(occupancy),
            ],
            if (showManagement) _managementRow(list),
          ],
        ),
        if (showManagement) ...[
          AgSection(
            title: 'Comptes rendus de gestion',
            trailing: reports == null
                ? null
                : Text(
                    reports.reports.length == 1
                        ? '1 document'
                        : '${reports.reports.length} documents',
                    style: AgText.caption,
                  ),
          ),
          if (due != null && due.mandants.isNotEmpty)
            HubDueCard(
              due: due,
              busy: list.busy,
              onCreate: access?.prepare ?? false
                  ? () => _createDrafts(due)
                  : null,
            ),
          if (reports != null && reports.reports.isEmpty)
            const AgEmpty(
              title: 'Aucun compte rendu',
              message: 'Les comptes rendus générés apparaissent ici.',
            )
          else if (reports != null)
            AgReg(
              padded: false,
              children: [
                for (final report in reports.reports)
                  HubReportRow(
                    report: report,
                    onTap: () => Navigator.pushNamed<Object?>(
                      context,
                      RouteName.agencyReport,
                      arguments: ResourceArgs(report.id),
                    ),
                  ),
              ],
            ),
        ],
        const AgSection(title: 'Plus de rapports'),
        AgReg(padded: false, children: [..._links(access)]),
      ],
    );
  }
}
