import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../models/agency_lead.dart';
import '../models/lead_enums.dart';
import '../viewmodels/leads_list_viewmodel.dart';
import '../widgets/lead_list_row.dart';

class const LeadsScreen({super.key}) extends StatefulWidget {
  @override
  State<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState() extends State<LeadsScreen> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _push(String route, {Object? arguments}) async {
    final viewModel = context.read<LeadsListViewModel>();
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeadsListViewModel>();
    final now = context.read<AppClock>().now();
    return KitScreen(
      root: true,
      actions: [
        KitIconButton(
          icon: KitIcons.plus,
          tooltip: 'Nouveau lead',
          onPressed: () => _push(RouteName.agencyLeadNew),
        ),
      ],
      body: Column(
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
                    child: Text(
                      'Leads',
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
                if (viewModel.state.dataOrNull != null)
                  KitStatusSelect(
                    label: 'Filtrer par statut',
                    selected: viewModel.filter.index,
                    onSelected: (index) =>
                        viewModel.setFilter(LeadFilter.values[index]),
                    options: [
                      for (final filter in LeadFilter.values)
                        KitSelectOption(
                          label: filter.label,
                          count: viewModel.count(filter),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          if (viewModel.state.dataOrNull != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KitLayout.gutter,
                0,
                KitLayout.gutter,
                6,
              ),
              child: KitSearchField(
                controller: _query,
                hint: 'Rechercher un prospect ou un bien…',
                semanticLabel: 'Rechercher un lead',
                onChanged: viewModel.search,
              ),
            ),
          Expanded(
            child: AsyncBody<List<AgencyLead>>(
              state: viewModel.state,
              skeleton: SkeletonKind.list,
              onRetry: viewModel.load,
              builder: (context, _) {
                final shown = viewModel.visible;
                return KitList(
                  onRefresh: viewModel.load,
                  children: [
                    if (shown.isEmpty)
                      const KitEmpty(
                        title: 'Aucun lead trouvé',
                        message: 'Les demandes de visite reçues sur vos annonces apparaissent ici.',
                      )
                    else
                      KitRegister(
                        children: [
                          for (final lead in shown)
                            LeadListRow(
                              key: ValueKey(lead.id),
                              lead: lead,
                              now: now,
                              onTap: () => _push(
                                RouteName.agencyLead,
                                arguments: ResourceArgs(lead.id),
                              ),
                            ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
