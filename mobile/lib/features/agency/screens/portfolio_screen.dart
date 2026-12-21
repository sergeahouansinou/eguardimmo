import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/display/display_list_view.dart';
import '../../../core/display/list_display_controller.dart';
import '../../../core/display/list_display_options.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_choice_chip.dart';
import '../../../core/widgets/compact_row.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../models/portfolio.dart';
import '../viewmodels/agency_viewmodels.dart';
import '../widgets/agency_cards.dart';

class const PortfolioScreen({super.key}) extends StatefulWidget {
  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState() extends State<PortfolioScreen> {
  bool _leases = false;

  @override
  Widget build(BuildContext context) {
    final leases = context.watch<AgencyLeasesViewModel>();
    return SubPageScaffold(
      title: 'Portefeuille',
      fallbackRoute: RouteName.agencyHome,
      bottom: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppChoiceChip(
                label: 'Biens',
                selected: !_leases,
                onSelected: () => setState(() => _leases = false),
              ),
              AppChoiceChip(
                label: 'Baux',
                selected: _leases,
                onSelected: () => setState(() => _leases = true),
              ),
              if (_leases)
                for (final filter in LeaseFilter.values)
                  AppChoiceChip(
                    label: filter.label,
                    selected: filter == leases.filter,
                    onSelected: () => leases.select(filter),
                  ),
            ],
          ),
        ),
      ),
      body: _leases ? const _Leases() : const _Properties(),
    );
  }
}

class const _Properties() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AgencyPropertiesViewModel>();
    void open(AgencyProperty property) => Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyProperty,
      arguments: ItemArgs(property),
    );
    return DisplayListView<AgencyProperty>(
      controller: context.read<ListDisplayController<AgencyProperty>>(),
      state: viewModel.state,
      onRefresh: viewModel.load,
      emptyMessage: 'Aucun bien dans le portefeuille.',
      itemBuilder: (context, property, mode) => switch (mode) {
        DisplayMode.compact => CompactRow(
          title: property.name,
          subtitle: '${property.kind.label} · ${property.address.city}',
          trailing:
              '${property.activeUnits} lot${property.activeUnits > 1 ? 's' : ''}',
          onTap: () => open(property),
        ),
        _ => PropertyCard(property: property, onTap: () => open(property)),
      },
    );
  }
}

class const _Leases() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AgencyLeasesViewModel>();
    void open(AgencyLease lease) => Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyLease,
      arguments: ItemArgs(lease),
    );
    return DisplayListView<AgencyLease>(
      controller: context.read<ListDisplayController<AgencyLease>>(),
      state: viewModel.state,
      onRefresh: viewModel.load,
      emptyMessage: 'Aucun bail dans cette situation.',
      itemBuilder: (context, lease, mode) => switch (mode) {
        DisplayMode.compact => CompactRow(
          title: lease.tenantNames.isEmpty
              ? 'Aucun locataire renseigné'
              : lease.tenantNames.join(', '),
          subtitle: [lease.phase.label, ?lease.unitLabel].join(' · '),
          trailing: lease.endDate == null
              ? null
              : 'Fin ${Formatters.dateLong(lease.endDate!)}',
          onTap: () => open(lease),
        ),
        _ => LeaseCard(lease: lease, onTap: () => open(lease)),
      },
    );
  }
}
