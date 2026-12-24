import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/services/api_client.dart';
import '../auth/viewmodels/session_viewmodel.dart';
import 'models/pro_application.dart';
import 'screens/pro_discovery_screen.dart';
import 'screens/pro_request_screen.dart';
import 'screens/pro_wizard_screen.dart';
import 'services/pro_application_service.dart';
import 'viewmodels/pro_request_viewmodel.dart';

Widget? proApplicationPage(String? name, Object? arguments) => switch (name) {
  RouteName.proDiscovery => const ProDiscoveryScreen(),
  RouteName.proAssistant => Provider<ProApplicationService>(
    create: (context) => ProApplicationService(context.read<ApiClient>()),
    child: ProWizardScreen(
      correcting: arguments is ProApplication ? arguments : null,
    ),
  ),
  RouteName.proRequest => MultiProvider(
    providers: [
      Provider<ProApplicationService>(
        create: (context) => ProApplicationService(context.read<ApiClient>()),
      ),
      ChangeNotifierProxyProvider<SessionViewModel, ProRequestViewModel>(
        create: (context) =>
            ProRequestViewModel(context.read<ProApplicationService>()),
        update: (_, session, viewModel) => viewModel!..bind(session.user?.id),
      ),
    ],
    child: const ProRequestScreen(),
  ),
  _ => null,
};
