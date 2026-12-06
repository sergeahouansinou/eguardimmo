import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_choice_chip.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../models/tenant_lease.dart';
import '../viewmodels/tenant_leases_viewmodels.dart';
import '../widgets/lease_card.dart';

class const LeasesScreen({super.key}) extends StatefulWidget {
  static bool matches(TenantLease lease, LeasePhase? phase, String query) {
    if (phase != null && lease.phase != phase) return false;
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    final unit = lease.mainUnit;
    return [
      lease.reference,
      lease.agencyName,
      if (unit != null) ...[
        unit.reference,
        unit.propertyName,
        unit.typeLabel,
        unit.address.oneLine,
      ],
    ].any((text) => text.toLowerCase().contains(needle));
  }

  @override
  State<LeasesScreen> createState() => _LeasesScreenState();
}

class _LeasesScreenState() extends State<LeasesScreen> {
  static const _filters = [
    LeasePhase.running,
    LeasePhase.notice,
    LeasePhase.upcoming,
    LeasePhase.ended,
  ];

  final _search = TextEditingController();
  LeasePhase? _phase;

  @override
  void initState() {
    super.initState();
    _search.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _search
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantLeasesViewModel>();
    return SubPageScaffold(
      title: 'Mes biens',
      fallbackRoute: RouteName.tenantHome,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<List<TenantLease>>(
          skeleton: SkeletonKind.list,
          state: viewModel.state,
          onRetry: viewModel.load,
          isEmpty: (leases) => leases.isEmpty,
          emptyMessage: 'Aucun bail n’est rattaché à votre compte.',
          builder: (context, leases) {
            final shown = [
              for (final lease in leases)
                if (LeasesScreen.matches(lease, _phase, _search.text)) lease,
            ];
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                ChipRow(
                  children: [
                    AppChoiceChip(
                      label: 'Tous',
                      selected: _phase == null,
                      onSelected: () => setState(() => _phase = null),
                    ),
                    for (final phase in _filters)
                      AppChoiceChip(
                        label: phase.label,
                        selected: _phase == phase,
                        onSelected: () => setState(() => _phase = phase),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    hintText: 'Rechercher : résidence, adresse, référence',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (shown.isEmpty)
                  Text(
                    'Aucun bien ne correspond à votre recherche.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                for (var i = 0; i < shown.length; i++)
                  RuledItem(
                    position: RuledPosition.of(i, shown.length),
                    child: LeaseCard(
                      lease: shown[i],
                      onTap: () => Navigator.pushNamed<Object?>(
                        context,
                        RouteName.tenantLease,
                        arguments: ResourceArgs(shown[i].id),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
