import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/app_clock.dart';
import '../widgets/scoped_agency_page.dart';
import 'display/reservation_format.dart';
import 'screens/reservation_calendar_screen.dart';
import 'screens/reservation_detail_screen.dart';
import 'screens/reservation_form_screen.dart';
import 'screens/reservations_screen.dart';
import 'services/reservations_service.dart';
import 'viewmodels/reservation_calendar_viewmodel.dart';
import 'viewmodels/reservation_form_viewmodel.dart';
import 'viewmodels/reservation_viewmodel.dart';
import 'viewmodels/reservations_viewmodel.dart';

Widget? agencyReservationsPage(String? name, Object? arguments) =>
    switch (name) {
      RouteName.agencyReservationsHome => scopedAgencyPage(
        providers: (context, organization) => [
          ChangeNotifierProvider(
            create: (_) => ReservationsViewModel(
              ReservationsService(context.read<ApiClient>()),
              organization,
            )..load(),
          ),
        ],
        child: const ReservationsScreen(),
      ),
      RouteName.agencyReservationCalendar => scopedAgencyPage(
        providers: (context, organization) => [
          ChangeNotifierProvider(
            create: (_) => ReservationCalendarViewModel(
              ReservationsService(context.read<ApiClient>()),
              organization,
              ReservationFormat.dayOf(context.read<AppClock>().now()),
            )..load(),
          ),
        ],
        child: const ReservationCalendarScreen(),
      ),
      RouteName.agencyReservation => switch (arguments) {
        final ResourceArgs args when args.isValid => scopedAgencyPage(
          providers: (context, organization) => [
            ChangeNotifierProvider(
              key: ValueKey(args.id),
              create: (_) => ReservationViewModel(
                ReservationsService(context.read<ApiClient>()),
                organization,
                args.id,
              )..load(),
            ),
          ],
          child: const ReservationDetailScreen(),
        ),
        _ => const RouteErrorScreen(),
      },
      RouteName.agencyReservationNew => scopedAgencyPage(
        providers: (context, organization) => [
          ChangeNotifierProvider(
            create: (_) => ReservationFormViewModel(
              ReservationsService(context.read<ApiClient>()),
              organization,
            )..load(),
          ),
        ],
        child: const ReservationFormScreen(),
      ),
      _ => null,
    };
