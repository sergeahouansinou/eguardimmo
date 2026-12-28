import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/case_summary.dart';
import '../viewmodels/cases_viewmodel.dart';
import '../viewmodels/recovery_viewmodels.dart';
import '../widgets/case_filter_sheet.dart';
import '../widgets/case_row.dart';
import '../widgets/case_stats_box.dart';
import '../widgets/debt_banner.dart';
import '../widgets/framed.dart';
import '../widgets/recovery_controls.dart';
import '../widgets/recovery_icons.dart';

/// Recouvrement : chiffres du moment, impayés sans dossier, puis la liste des
/// dossiers avec recherche et filtres.
class const RecoveryHomeScreen({super.key}) extends StatelessWidget {
  Future<void> _openFilters(BuildContext context, CasesViewModel cases) =>
      showAppSheet<void>(
        context,
        builder: (_) => CaseFilterSheet(viewModel: cases),
      );

  void _openNew(BuildContext context) =>
      Navigator.pushNamed<Object?>(context, RouteName.agencyRecoveryOpen);

  @override
  Widget build(BuildContext context) {
    final cases = context.watch<CasesViewModel>();
    final debts = context.watch<DebtBookViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    final canWrite = access?.recoveryWrite ?? false;
    final p = context.palette;
    return SubPageScaffold(
      title: 'Recouvrements',
      fallbackRoute: RouteName.agencyHome,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canWrite)
            AppIconButton(
              icon: RecoveryIcons.newCase,
              tooltip: 'Nouveau dossier',
              color: p.primary,
              onPressed: () => _openNew(context),
            ),
          AppIconButton(
            icon: RecoveryIcons.filter,
            tooltip: 'Filtres',
            onPressed: () => _openFilters(context, cases),
          ),
        ],
      ),
      bottom: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenGutter,
          AppSpacing.sm,
          AppSpacing.screenGutter,
          AppSpacing.sm,
        ),
        child: SearchBox(
          placeholder: 'Rechercher un dossier…',
          semanticLabel: 'Rechercher un dossier',
          initial: cases.query,
          onChanged: cases.search,
        ),
      ),
      body: AsyncBody<List<CaseSummary>>(
        state: cases.state,
        onRetry: cases.load,
        skeleton: SkeletonKind.list,
        builder: (context, all) => RefreshIndicator(
          onRefresh: () => Future.wait([cases.load(), debts.load()]),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenGutter,
              AppSpacing.xs,
              AppSpacing.screenGutter,
              AppSpacing.screenGutter,
            ),
            children: [
              DebtBanner(
                state: debts.state,
                onRetry: debts.load,
                onOpen: canWrite ? () => _openNew(context) : null,
              ),
              const SizedBox(height: AppSpacing.md),
              if (cases.overview case final overview?) ...[
                CaseStatsBox(overview: overview),
                const SizedBox(height: AppSpacing.md),
              ],
              if (!cases.filter.isDefault) ...[
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilterTag(
                    label: cases.filter.label,
                    onClear: cases.resetFilter,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              if (cases.visible.isEmpty)
                const EmptyPanel(
                  title: 'Aucun dossier de recouvrement',
                  message: 'Modifiez votre recherche ou vos filtres.',
                )
              else
                FramedRows(
                  children: [
                    for (final item in cases.visible)
                      CaseRow(
                        summary: item,
                        onTap: () => Navigator.pushNamed<Object?>(
                          context,
                          RouteName.agencyRecoveryCase,
                          arguments: ResourceArgs(item.recoveryCase.id),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
