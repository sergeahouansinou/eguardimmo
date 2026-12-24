import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/state/load_state.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/installment.dart';
import '../models/lease_entry.dart';
import '../models/tenant_lease.dart';
import '../viewmodels/installments_viewmodel.dart';
import '../viewmodels/tenant_leases_viewmodels.dart';
import '../widgets/lease_row.dart';

enum LeaseFilter(final String label, final LeasePhase? phase) {
  all('Tous', null),
  running('En cours', LeasePhase.running),
  notice('Congé donné', LeasePhase.notice),
  ended('Terminés', LeasePhase.ended),
}

/// Écran 188 : « Mes biens ».
class const LeasesScreen({super.key}) extends StatefulWidget {
  static bool matches(LeaseEntry entry, LeaseFilter filter, String query) {
    if (filter.phase != null && entry.lease.phase != filter.phase) return false;
    final text = query.trim().toLowerCase();
    if (text.isEmpty) return true;
    return '${entry.title} ${entry.address} ${entry.lease.reference}'
        .toLowerCase()
        .contains(text);
  }

  @override
  State<LeasesScreen> createState() => _LeasesScreenState();
}

class _LeasesScreenState() extends State<LeasesScreen> {
  final _search = TextEditingController();
  LeaseFilter _filter = LeaseFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
    _search.clear();
    _filter = LeaseFilter.all;
  });

  Future<void> _refresh(
    TenantLeasesViewModel leases,
    InstallmentsViewModel installments,
  ) async {
    await Future.wait([leases.load(), installments.load()]);
  }

  @override
  Widget build(BuildContext context) {
    final leases = context.watch<TenantLeasesViewModel>();
    final installments = context.watch<InstallmentsViewModel>();
    final entries = switch (leases.state.dataOrNull) {
      final data? => LeaseEntry.build(data, installments.all),
      null => const <LeaseEntry>[],
    };
    return SpaceRoot(
      subtitle: 'Espace locataire',
      title: 'Mes biens',
      titleAction: entries.isEmpty
          ? null
          : StatusSelect<LeaseFilter>(
              neutral: LeaseFilter.all,
              selected: _filter,
              onSelected: (value) => setState(() => _filter = value),
              options: [
                for (final filter in LeaseFilter.values)
                  StatusOption(
                    value: filter,
                    label: filter.label,
                    count: filter.phase == null
                        ? entries.length
                        : entries
                              .where((e) => e.lease.phase == filter.phase)
                              .length,
                  ),
              ],
            ),
      pinned: [
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 4, 26, 8),
          child: SpSearch(
            controller: _search,
            hint: 'Rechercher un bien…',
            label: 'Rechercher un bien',
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
      body: AsyncBody<List<TenantLease>>(
        skeleton: SkeletonKind.list,
        state: leases.state,
        onRetry: leases.load,
        builder: (context, _) {
          final shown = [
            for (final entry in entries)
              if (LeasesScreen.matches(entry, _filter, _search.text)) entry,
          ];
          return SpScroll(
            top: 10,
            onRefresh: () => _refresh(leases, installments),
            children: [
              if (installments.state case Failed<List<Installment>>())
                _AmountsNotice(onRetry: installments.load),
              if (shown.isEmpty)
                SpEmpty(
                  icon: SpIcons.home,
                  title: 'Aucun bien trouvé',
                  message: entries.isEmpty
                      ? 'Aucun bail n’est rattaché à votre compte.'
                      : 'Vos baux immobiliers apparaîtront ici. Modifiez la recherche ou le filtre pour les afficher.',
                  actions: [
                    if (entries.isNotEmpty)
                      SpTextButton(
                        label: 'Voir tous mes biens',
                        icon: SpIcons.seeAll,
                        onPressed: _reset,
                      ),
                  ],
                )
              else
                RegGroup(
                  children: [
                    for (final entry in shown)
                      LeaseRow(
                        entry: entry,
                        onTap: () => Navigator.pushNamed<Object?>(
                          context,
                          RouteName.tenantLease,
                          arguments: ResourceArgs(entry.lease.id),
                        ),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class const _AmountsNotice({required final Future<void> Function() onRetry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: NoteLine(
            icon: SpIcons.warning,
            text: 'Les loyers et restes dus sont momentanément indisponibles.',
          ),
        ),
        SpTextButton(label: 'Réessayer', onPressed: onRetry),
      ],
    );
  }
}
