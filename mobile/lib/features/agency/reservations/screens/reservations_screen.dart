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
import '../display/reservation_format.dart';
import '../models/reservation.dart';
import '../models/reservation_filter.dart';
import '../viewmodels/reservations_viewmodel.dart';
import '../widgets/reservation_filter_sheet.dart';
import '../widgets/reservation_icons.dart';
import '../widgets/reservation_row.dart';
import '../widgets/reservation_stats_grid.dart';

class const ReservationsScreen({super.key}) extends StatefulWidget {
  @override
  State<ReservationsScreen> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState() extends State<ReservationsScreen> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _push(String route, {Object? arguments}) async {
    final viewModel = context.read<ReservationsViewModel>();
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReservationsViewModel>();
    final today = ReservationFormat.dayOf(context.read<AppClock>().now());
    return KitScreen(
      root: true,
      actions: [
        KitIconButton(
          icon: KitIcons.plus,
          tooltip: 'Nouvelle réservation',
          size: 24,
          onPressed: () => _push(RouteName.agencyReservationNew),
        ),
        KitIconButton(
          icon: ReservationIcons.calendar,
          tooltip: 'Vue calendrier',
          size: 24,
          onPressed: () => _push(RouteName.agencyReservationCalendar),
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
                      'Réservations',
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
                    selected: ReservationFilter.statusOptions.indexOf(
                      viewModel.filter.status,
                    ),
                    onSelected: (index) => viewModel.setStatus(
                      ReservationFilter.statusOptions[index],
                    ),
                    options: [
                      for (final status in ReservationFilter.statusOptions)
                        KitSelectOption(
                          label: ReservationFilter.statusOptionLabel(status),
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
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: KitSearchField(
                      controller: _query,
                      hint: 'Voyageur, référence, hébergement…',
                      semanticLabel: 'Rechercher une réservation',
                      onChanged: viewModel.search,
                    ),
                  ),
                  _FilterButton(
                    active: viewModel.filter.unitRef != null,
                    onPressed: () =>
                        showReservationFilterSheet(context, viewModel),
                  ),
                ],
              ),
            ),
          Expanded(
            child: AsyncBody<List<Reservation>>(
              state: viewModel.state,
              skeleton: SkeletonKind.list,
              onRetry: viewModel.load,
              builder: (context, all) {
                final shown = viewModel.visible;
                final stats = viewModel.statsAt(today);
                final revenue = stats.monthRevenue;
                return KitList(
                  onRefresh: viewModel.load,
                  children: [
                    ReservationStatsGrid(stats: stats),
                    if (revenue != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          spacing: 8,
                          children: [
                            Flexible(
                              child: Text(
                                'Revenu du mois · '
                                '${ReservationFormat.monthYearShort(today)}',
                                style: KitText.sub,
                              ),
                            ),
                            Text(
                              revenue.text,
                              style: KitText.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (shown.isEmpty)
                      KitEmpty(
                        title: all.isEmpty
                            ? 'Aucune réservation'
                            : 'Aucune réservation trouvée',
                        message: all.isEmpty
                            ? 'Les séjours créés par l’agence ou réservés en ligne apparaissent ici.'
                            : 'Modifiez votre recherche ou vos filtres.',
                        icon: ReservationIcons.empty,
                      )
                    else
                      KitRegister(
                        children: [
                          for (final reservation in shown)
                            ReservationRow(
                              key: ValueKey(reservation.id),
                              reservation: reservation,
                              onTap: () => _push(
                                RouteName.agencyReservation,
                                arguments: ResourceArgs(reservation.id),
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

class const _FilterButton({
  required final bool active,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Filtres',
    child: Semantics(
      button: true,
      selected: active,
      label: 'Filtres',
      excludeSemantics: true,
      child: Material(
        color: active ? KitColors.accentFill : KitColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: active ? KitColors.accent : KitColors.border),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 40,
            child: Icon(
              ReservationIcons.filter,
              size: 22,
              color: active ? KitColors.onAccent : KitColors.accent,
            ),
          ),
        ),
      ),
    ),
  );
}
