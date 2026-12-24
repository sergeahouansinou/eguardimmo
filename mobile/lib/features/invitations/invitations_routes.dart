import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/services/api_client.dart';
import '../auth/viewmodels/session_viewmodel.dart';
import 'screens/invitations_screen.dart';
import 'services/invitations_service.dart';
import 'viewmodels/invitations_viewmodel.dart';

Widget? invitationsPage(String? name, Object? arguments) => switch (name) {
  RouteName.invitations => MultiProvider(
    providers: [
      Provider<InvitationsService>(
        create: (context) => InvitationsService(context.read<ApiClient>()),
      ),
      ChangeNotifierProxyProvider<SessionViewModel, InvitationsViewModel>(
        create: (context) =>
            InvitationsViewModel(context.read<InvitationsService>()),
        update: (_, session, viewModel) => viewModel!..bind(session.user?.id),
      ),
    ],
    child: const InvitationsScreen(),
  ),
  _ => null,
};
