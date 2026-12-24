import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../../models/agency_access.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/lease_access.dart';
import '../models/lease_summary.dart';
import '../viewmodels/leases_list_viewmodel.dart';
import '../widgets/list/lease_filter_sheet.dart';
import '../widgets/list/lease_icons.dart';
import '../widgets/list/lease_register_row.dart';

class const LeasesScreen({super.key}) extends StatefulWidget {
  @override
  State<LeasesScreen> createState() => _LeasesScreenState();
}

class _LeasesScreenState() extends State<LeasesScreen> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _open(LeaseSummary lease) async {
    final viewModel = context.read<LeasesListViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyLease,
      arguments: ResourceArgs(lease.id),
    );
    if (mounted) await viewModel.load();
  }

  Future<void> _create() async {
    final viewModel = context.read<LeasesListViewModel>();
    await Navigator.pushNamed<Object?>(context, RouteName.agencyLeaseForm);
    if (mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeasesListViewModel>();
    final AgencyAccess? access = context
        .watch<AgencyAccessViewModel>()
        .state
        .dataOrNull;
    return KitScreen(
      root: true,
      actions: [
        if (LeaseAccess.canWrite(access))
          KitIconButton(
            icon: KitIcons.plus,
            tooltip: 'Nouveau contrat',
            onPressed: _create,
          ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              KitLayout.gutter,
              2,
              KitLayout.gutter,
              6,
            ),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: const Text(
                      'Contrats',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 26,
                        height: 32 / 26,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.52,
                        color: KitColors.text,
                      ),
                    ),
                  ),
                ),
                KitStatusSelect(
                  label: 'Filtrer par statut',
                  selected: viewModel.tab.index,
                  options: [
                    for (final tab in LeaseStatusTab.values)
                      KitSelectOption(
                        label: tab.label,
                        count: viewModel.count(tab),
                      ),
                  ],
                  onSelected: (index) =>
                      viewModel.selectTab(LeaseStatusTab.values[index]),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              KitLayout.gutter,
              4,
              KitLayout.gutter,
              8,
            ),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: KitSearchField(
                    controller: _query,
                    hint: 'Bien, locataire, référence…',
                    semanticLabel: 'Rechercher un contrat',
                    onChanged: viewModel.search,
                  ),
                ),
                _FilterButton(
                  active: viewModel.filtersActive,
                  onPressed: () => showLeaseFilterSheet(context, viewModel),
                ),
              ],
            ),
          ),
          Expanded(
            child: AsyncBody<List<LeaseSummary>>(
              state: viewModel.state,
              onRetry: viewModel.load,
              skeleton: SkeletonKind.list,
              builder: (context, _) =>
                  _Leases(viewModel: viewModel, onOpen: _open),
            ),
          ),
        ],
      ),
    );
  }
}

class const _FilterButton({
  required final bool active,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Filtres',
      child: Semantics(
        button: true,
        label: 'Filtres',
        value: active ? 'actifs' : null,
        excludeSemantics: true,
        child: Material(
          color: KitColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
              color: active ? KitColors.accent : KitColors.border,
            ),
          ),
          child: InkWell(
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            onTap: onPressed,
            child: const SizedBox.square(
              dimension: 40,
              child: Icon(LeaseIcons.filter, size: 20, color: KitColors.accent),
            ),
          ),
        ),
      ),
    );
  }
}

class const _Leases({
  required final LeasesListViewModel viewModel,
  required final ValueChanged<LeaseSummary> onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final leases = viewModel.visible;
    return KitList(
      onRefresh: viewModel.load,
      children: [
        if (leases.isEmpty)
          const KitEmpty(
            title: 'Aucun contrat trouvé',
            message: 'Modifiez votre recherche ou vos filtres.',
            icon: LeaseIcons.house,
          )
        else ...[
          const _ListHeader(),
          KitRegister(
            children: [
              for (final lease in leases)
                LeaseRegisterRow(lease: lease, onTap: () => onOpen(lease)),
            ],
          ),
        ],
        if (viewModel.loadingMore)
          const Text('Chargement des baux suivants…', style: KitText.sub),
        if (viewModel.moreError case final message?) ...[
          KitNote(text: message, color: KitColors.error),
          Align(
            alignment: Alignment.centerLeft,
            child: KitTextButton(
              label: 'Réessayer',
              onPressed: viewModel.retryMore,
            ),
          ),
        ],
      ],
    );
  }
}

class const _ListHeader() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 11,
      height: 14 / 11,
      fontWeight: FontWeight.w700,
      color: KitColors.muted,
    );
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: 8,
        children: [
          Flexible(
            child: Text(
              'Propriété / locataire',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          Text('Statut', style: style),
        ],
      ),
    );
  }
}
