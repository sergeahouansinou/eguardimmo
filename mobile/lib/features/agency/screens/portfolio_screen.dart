import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/display/display_list_view.dart';
import '../../../core/display/display_sheet.dart';
import '../../../core/display/list_display_controller.dart';
import '../../../core/display/list_display_options.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_choice_chip.dart';
import '../../../core/widgets/compact_row.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../forms/select_field.dart';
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
    final ListDisplayController<Object?> display = _leases
        ? context.read<ListDisplayController<AgencyLease>>()
        : context.read<ListDisplayController<AgencyProperty>>();
    final kind = _KindSelect(
      leases: _leases,
      onChanged: (value) => setState(() => _leases = value),
    );
    return SubPageScaffold(
      title: 'Portefeuille',
      fallbackRoute: RouteName.agencyHome,
      action: _FilterAction(
        onPressed: () => _leases
            ? showDisplaySheet(
                context,
                context.read<ListDisplayController<AgencyLease>>(),
              )
            : showDisplaySheet(
                context,
                context.read<ListDisplayController<AgencyProperty>>(),
              ),
        controller: display,
      ),
      bottom: _leases
          ? Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenGutter,
                AppSpacing.md,
                AppSpacing.screenGutter,
                0,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final filter in LeaseFilter.values)
                      AppChoiceChip(
                        label: filter.label,
                        selected: filter == leases.filter,
                        onSelected: () => leases.select(filter),
                      ),
                  ],
                ),
              ),
            )
          : null,
      body: _leases ? _Leases(kind) : _Properties(kind),
    );
  }
}

class const _FilterAction({
  required final ListDisplayController<Object?> controller,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final active = controller.spec.activeCount(controller.options);
      return IconButton(
        tooltip: active == 0 ? 'Affichage' : 'Affichage · $active',
        icon: Badge(
          isLabelVisible: active > 0,
          label: Text('$active'),
          child: Icon(Icons.tune_rounded, color: context.palette.link),
        ),
        onPressed: onPressed,
      );
    },
  );
}

class const _KindSelect({
  required final bool leases,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label = leases ? 'Baux' : 'Biens';
    return Semantics(
      button: true,
      label: 'Afficher : $label',
      excludeSemantics: true,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppSpacing.control),
        ),
        onPressed: () async {
          final picked = await showSelectSheet<bool>(
            context,
            title: 'Afficher',
            selected: leases,
            options: const [
              SelectOption(value: false, label: 'Biens'),
              SelectOption(value: true, label: 'Baux'),
            ],
          );
          if (picked != null) onChanged(picked.value);
        },
        iconAlignment: IconAlignment.end,
        icon: const Icon(Icons.expand_more_rounded, size: AppSpacing.icon),
        label: Text(label),
      ),
    );
  }
}

class const _Properties(final Widget kind) extends StatelessWidget {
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
      barTrailing: kind,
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

class const _Leases(final Widget kind) extends StatelessWidget {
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
      barTrailing: kind,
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
