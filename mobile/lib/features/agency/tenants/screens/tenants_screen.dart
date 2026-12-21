import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/display/list_display_options.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../recovery/widgets/debt_widgets.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/tenant_summary.dart';
import '../viewmodels/tenants_viewmodels.dart';
import '../widgets/tenant_card.dart';

/// Locataires de l'agence : recherche, tri, filtres, dette et situation du
/// bail en un coup d'œil ; chaque ligne ouvre la fiche.
class const TenantsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantsViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    void open(TenantSummary tenant) => Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyTenant,
      arguments: ResourceArgs(tenant.id),
    );
    return SubPageScaffold(
      title: 'Locataires',
      fallbackRoute: RouteName.agencyHome,
      action: (access?.partiesWrite ?? false)
          ? TextButton(
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.agencyTenantNew,
              ).then((_) => viewModel.load()),
              child: const Text('Nouveau'),
            )
          : null,
      body: DisplayListView<TenantSummary>(
        controller: context.read<ListDisplayController<TenantSummary>>(),
        state: viewModel.state,
        onRefresh: viewModel.load,
        emptyMessage: 'Aucun locataire. Créez le premier avec « Nouveau ».',
        header: [
          if (viewModel.state.dataOrNull case final tenants?)
            _Summary(tenants: tenants),
        ],
        itemBuilder: (context, tenant, mode) => switch (mode) {
          DisplayMode.compact => CompactRow(
            title: tenant.name,
            subtitle: [
              tenant.state.label,
              if (tenant.inDebt && tenant.daysOverdue != null)
                daysLate(tenant.daysOverdue!),
            ].join(' · '),
            trailing: tenant.inDebt ? tenant.debt!.text : null,
            onTap: () => open(tenant),
          ),
          _ => TenantCard(tenant: tenant, onTap: () => open(tenant)),
        },
      ),
    );
  }
}

class const _Summary({required final List<TenantSummary> tenants})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final inDebt = tenants.where((t) => t.inDebt).length;
    final running = tenants.where((t) => t.state == TenantState.running).length;
    return InfoCard(
      child: Column(
        children: [
          KeyValueRow(label: 'Locataires', value: '${tenants.length}'),
          KeyValueRow(label: 'Baux en cours', value: '$running'),
          KeyValueRow(label: 'En impayé', value: '$inDebt'),
        ],
      ),
    );
  }
}
