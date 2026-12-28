import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../../leases/models/lease_action_args.dart';
import '../../shared/lookup_models.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/tenant_summary.dart';
import '../viewmodels/tenants_list_viewmodel.dart';
import '../widgets/list/tenant_list_row.dart';

class const TenantsScreen({super.key}) extends StatefulWidget {
  @override
  State<TenantsScreen> createState() => _TenantsScreenState();
}

class _TenantsScreenState() extends State<TenantsScreen> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _push(
    String route, {
    Object? arguments,
    bool reload = false,
  }) async {
    final viewModel = context.read<TenantsViewModel>();
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (reload && mounted) await viewModel.load();
  }

  Future<void> _remind(TenantsViewModel viewModel, TenantSummary tenant) async {
    final result = await viewModel.remind(tenant);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        final outcome = viewModel.lastOutcome;
        final sent = outcome?.sent ?? false;
        showKitToast(
          context,
          sent
              ? 'Relance envoyée à ${tenant.name}'
              : outcome?.label ?? 'Relance traitée.',
          warning: !sent,
        );
      case WriteRefused(:final message):
        showKitToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantsViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    final canWrite = access?.partiesWrite ?? false;
    final canRemind = access?.recoveryWrite ?? false;
    return KitScreen(
      root: true,
      actions: [
        if (canWrite)
          KitIconButton(
            icon: KitIcons.plus,
            tooltip: 'Nouveau locataire',
            onPressed: () => _push(RouteName.agencyTenantNew, reload: true),
          ),
      ],
      body: AsyncBody<List<TenantSummary>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.list,
        builder: (context, _) {
          // Texte très agrandi : la phrase figée ne laisserait rien à la liste.
          final pinHeadline = MediaQuery.textScalerOf(context).scale(1) <= 1.3;
          final headline = _Headline(
            total: viewModel.all.length,
            overdue: viewModel.lateCount,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  KitLayout.gutter,
                  4,
                  KitLayout.gutter,
                  10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    if (pinHeadline) headline,
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: KitSearchField(
                            controller: _query,
                            hint: 'Rechercher un locataire…',
                            semanticLabel: 'Rechercher un locataire',
                            onChanged: viewModel.search,
                          ),
                        ),
                        KitStatusSelect(
                          label: 'Filtrer par statut',
                          selected: viewModel.filter.index,
                          options: [
                            for (final filter in TenantFilter.values)
                              KitSelectOption(
                                label: filter.label,
                                count: viewModel.count(filter),
                              ),
                          ],
                          onSelected: (index) =>
                              viewModel.setFilter(TenantFilter.values[index]),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: KitList(
                  gap: 10,
                  onRefresh: viewModel.load,
                  children: [
                    if (!pinHeadline) headline,
                    if (viewModel.visible.isEmpty)
                      const KitEmpty(
                        title: 'Aucun locataire trouvé',
                        message: 'Modifiez votre recherche ou le filtre.',
                      )
                    else
                      KitRegister(
                        radius: 12,
                        children: [
                          for (final tenant in viewModel.visible)
                            TenantListRow(
                              key: ValueKey(tenant.id),
                              tenant: tenant,
                              currency: viewModel.currency,
                              expanded: viewModel.expandedId == tenant.id,
                              reminded: viewModel.reminded(tenant.id),
                              busy: viewModel.busy,
                              onToggle: () => viewModel.toggle(tenant.id),
                              onOpen: () => _push(
                                RouteName.agencyTenant,
                                arguments: ResourceArgs(tenant.id),
                                reload: true,
                              ),
                              onReceipts: () => _push(
                                RouteName.agencyTenantReceipts,
                                arguments: ResourceArgs(tenant.id),
                              ),
                              onRemind: canRemind
                                  ? () => _remind(viewModel, tenant)
                                  : null,
                              onCreateLease: canWrite
                                  ? () => _push(
                                      RouteName.agencyLeaseForm,
                                      arguments: LeaseFormArgs(
                                        tenant: PartyOption(
                                          id: tenant.id,
                                          name: tenant.name,
                                          kind: tenant.party.kind.key,
                                          email: tenant.party.email,
                                          phone: tenant.party.phone,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class const _Headline({required final int total, required final int overdue})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: KitHeadline(
      spans: [
        KitHeadlineSpan('$total', tone: KitHeadlineSpan.accent),
        KitHeadlineSpan(total > 1 ? ' locataires, ' : ' locataire, '),
        KitHeadlineSpan('$overdue', tone: KitHeadlineSpan.danger),
        const KitHeadlineSpan(' en retard de paiement.'),
      ],
    ),
  );
}
