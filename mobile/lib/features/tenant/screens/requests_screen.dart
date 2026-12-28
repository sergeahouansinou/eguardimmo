import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/tenant_intervention.dart';
import '../viewmodels/requests_viewmodel.dart';
import '../widgets/request_presentation.dart';
import '../widgets/request_row.dart';

enum RequestFilter(final RequestState? state) {
  all(null),
  reported(RequestState.reported),
  inProgress(RequestState.inProgress),
  done(RequestState.done),
  declined(RequestState.declined),
  cancelled(RequestState.cancelled);

  String get label => state?.shortLabel ?? 'Tous';
}

/// Écran 194 : « Mes incidents ».
class const RequestsScreen({super.key}) extends StatefulWidget {
  static bool matches(
    TenantIntervention request,
    RequestFilter filter,
    String query,
  ) {
    if (filter.state != null && request.state != filter.state) return false;
    final text = query.trim().toLowerCase();
    if (text.isEmpty) return true;
    return '${request.title} ${request.place} ${request.natureLabel ?? ''}'
        .toLowerCase()
        .contains(text);
  }

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState() extends State<RequestsScreen> {
  final _search = TextEditingController();
  RequestFilter _state = RequestFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _report() =>
      Navigator.pushNamed<Object?>(context, RouteName.tenantNewRequest);

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RequestsViewModel>();
    final all = viewModel.state.dataOrNull ?? const <TenantIntervention>[];
    final now = DateTime.now();
    return SpaceRoot(
      subtitle: 'Espace locataire',
      title: 'Mes incidents',
      titleAction: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (all.isNotEmpty)
            StatusSelect<RequestFilter>(
              neutral: RequestFilter.all,
              selected: _state,
              onSelected: (value) => setState(() => _state = value),
              options: [
                for (final f in RequestFilter.values)
                  StatusOption(
                    value: f,
                    label: f.label,
                    count: f.state == null
                        ? all.length
                        : all.where((r) => r.state == f.state).length,
                  ),
              ],
            ),
          SpIconButton(
            icon: Icons.add_rounded,
            label: 'Signaler un incident',
            onPressed: _report,
          ),
        ],
      ),
      pinned: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
          child: SpSearch(
            controller: _search,
            hint: 'Rechercher un incident…',
            label: 'Rechercher un incident',
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
      body: AsyncBody<List<TenantIntervention>>(
        skeleton: SkeletonKind.list,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, _) {
          final shown = [
            for (final r in all)
              if (RequestsScreen.matches(r, _state, _search.text)) r,
          ];
          return SpScroll(
            top: 10,
            onRefresh: viewModel.load,
            children: [
              if (shown.isEmpty)
                SpEmpty(
                  icon: SpIcons.emptyIncident,
                  title: all.isEmpty
                      ? 'Aucun incident signalé'
                      : 'Aucun incident dans cette catégorie',
                  message: 'Signalez un problème dans votre logement et suivez son traitement en temps réel.',
                  actions: [
                    if (all.isNotEmpty)
                      SpButton(
                        label: 'Voir tous',
                        outline: true,
                        onPressed: () => setState(() {
                          _state = RequestFilter.all;
                          _search.clear();
                        }),
                      ),
                    SpButton(label: 'Signaler', onPressed: _report),
                  ],
                )
              else
                RegGroup(
                  children: [
                    for (final r in shown)
                      RequestRow(
                        request: r,
                        now: now,
                        onTap: () => Navigator.pushNamed<Object?>(
                          context,
                          RouteName.tenantRequest,
                          arguments: ResourceArgs(r.id),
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
