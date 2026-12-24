import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/services/app_clock.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../activity/screens/activity_screen.dart';
import '../activity/services/activity_service.dart';
import '../activity/viewmodels/activity_viewmodel.dart';
import '../services/agency_access_service.dart';
import '../widgets/agency_gate.dart';
import 'screens/subscription_screen.dart';
import 'services/subscription_service.dart';
import 'viewmodels/identity_viewmodel.dart';
import 'viewmodels/invoices_viewmodel.dart';
import 'viewmodels/subscription_viewmodel.dart';

Widget? agencySubscriptionPage(String? name, Object? arguments) =>
    switch (name) {
      RouteName.agencySubscription => _gated(subscriptionPageFor),
      RouteName.agencyActivity => _gated(activityPageFor),
      _ => null,
    };

Widget _gated(Widget Function(String organization) build) => ProfileRouteGate(
  builder: (_) => AgencyGate(builder: (_, organization) => build(organization)),
);

Widget subscriptionPageFor(String organization) => MultiProvider(
  key: ValueKey(organization),
  providers: [
    ChangeNotifierProvider(
      create: (c) => SubscriptionViewModel(
        c.read<SubscriptionService>(),
        c.read<AgencyAccessService>(),
        organization,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          InvoicesViewModel(c.read<SubscriptionService>(), organization),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          IdentityViewModel(c.read<SubscriptionService>(), organization)
            ..load(),
    ),
  ],
  child: const SubscriptionScreen(),
);

Widget activityPageFor(String organization) => MultiProvider(
  key: ValueKey(organization),
  providers: [
    ChangeNotifierProvider(
      create: (c) => ActivityViewModel(
        c.read<ActivityService>(),
        c.read<AppClock>(),
        organization,
      )..load(),
    ),
  ],
  child: const ActivityScreen(),
);
