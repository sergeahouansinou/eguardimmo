import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/routes/route_args.dart';
import '../../core/services/api_client.dart';
import '../auth/viewmodels/session_viewmodel.dart';
import 'screens/ownership_transfer_screen.dart';
import 'services/ownership_transfer_service.dart';
import 'viewmodels/ownership_transfer_viewmodel.dart';

Widget? ownershipTransferPage(
  String? name,
  Object? arguments,
) => switch (name) {
  RouteName.ownershipTransfer => MultiProvider(
    providers: [
      Provider<OwnershipTransferService>(
        create: (context) =>
            OwnershipTransferService(context.read<ApiClient>()),
      ),
      ChangeNotifierProxyProvider<SessionViewModel, OwnershipTransferViewModel>(
        create: (context) => OwnershipTransferViewModel(
          context.read<OwnershipTransferService>(),
          id: arguments is ResourceArgs ? arguments.id : null,
        ),
        update: (_, session, viewModel) => viewModel!..bind(session.user?.id),
      ),
    ],
    child: const OwnershipTransferScreen(),
  ),
  _ => null,
};
