import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../display/reservation_format.dart';
import '../models/reservation.dart';
import '../viewmodels/reservation_calendar_viewmodel.dart';
import '../widgets/reservation_icons.dart';
import '../widgets/reservation_month_grid.dart';

class const ReservationCalendarScreen({super.key}) extends StatelessWidget {
  Future<void> _open(BuildContext context, Reservation reservation) async {
    final viewModel = context.read<ReservationCalendarViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyReservation,
      arguments: ResourceArgs(reservation.id),
    );
    if (context.mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReservationCalendarViewModel>();
    return KitScreen(
      title: 'Calendrier',
      actions: [
        KitIconButton(
          icon: ReservationIcons.today,
          tooltip: 'Revenir à aujourd’hui',
          size: 18,
          onPressed: viewModel.goToday,
        ),
      ],
      body: AsyncBody<List<Reservation>>(
        state: viewModel.state,
        skeleton: SkeletonKind.detail,
        onRetry: viewModel.load,
        builder: (context, all) {
          final month = viewModel.month;
          final stays = viewModel.selectedStays;
          return KitList(
            onRefresh: viewModel.load,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  spacing: 6,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        KitIconButton(
                          icon: ReservationIcons.previous,
                          tooltip: 'Mois précédent',
                          color: KitColors.text2,
                          onPressed: month.hasPrevious
                              ? viewModel.previous
                              : null,
                        ),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Column(
                              children: [
                                Text(
                                  Formatters.monthYear(month.first),
                                  style: KitText.title.copyWith(fontSize: 15),
                                ),
                                Text(
                                  '${ReservationFormat.stays(month.staysInMonth(all))} ce mois',
                                  style: KitText.tiny,
                                ),
                              ],
                            ),
                          ),
                        ),
                        KitIconButton(
                          icon: ReservationIcons.next,
                          tooltip: 'Mois suivant',
                          color: KitColors.text2,
                          onPressed: month.hasNext ? viewModel.next : null,
                        ),
                      ],
                    ),
                    ReservationMonthGrid(
                      month: month,
                      reservations: all,
                      selected: viewModel.selected,
                      today: viewModel.today,
                      onSelect: viewModel.select,
                    ),
                  ],
                ),
              ),
              const ReservationLegend(),
              KitSection(
                title: ReservationFormat.weekdayDay(viewModel.selected),
                rule: false,
                trailing: Text(
                  ReservationFormat.stays(stays.length),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w600,
                    color: KitColors.okDark,
                  ),
                ),
              ),
              if (stays.isEmpty)
                const KitEmpty(
                  title: 'Aucune réservation ce jour',
                  message: 'Choisissez un autre jour dans le calendrier.',
                  icon: ReservationIcons.calendar,
                  verticalPadding: 24,
                )
              else
                KitRegister(
                  children: [
                    for (final stay in stays)
                      _StayRow(stay: stay, onTap: () => _open(context, stay)),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class const _StayRow({
  required final Reservation stay,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final dates =
        '${ReservationFormat.shortDay(stay.checkIn)} → '
        '${ReservationFormat.shortDay(stay.checkOut)} · ${stay.reference}';
    return Semantics(
      button: true,
      label:
          '${stay.travelerFirstName}, ${stay.status.label}, $dates, ${stay.unitTitle}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 0, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    Row(
                      spacing: 6,
                      children: [
                        Expanded(
                          child: Text(
                            stay.travelerFirstName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KitText.title,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            stay.status.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              height: 16 / 12,
                              fontWeight: FontWeight.w600,
                              color: stay.status.tone,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      dates,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KitText.sub,
                    ),
                    Row(
                      spacing: 4,
                      children: [
                        Icon(
                          ReservationIcons.unit,
                          size: 14,
                          color: KitColors.muted,
                        ),
                        Expanded(
                          child: Text(
                            stay.unitTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KitText.sub,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 34,
              child: Icon(
                ReservationIcons.next,
                size: 15,
                color: EgBrightness.pick(
                  const Color(0xFF9AAAAE),
                  EgTokens.darkTextSubtle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
