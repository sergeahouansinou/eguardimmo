import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/routes/route_args.dart';
import '../../core/services/api_client.dart';
import '../auth/viewmodels/session_viewmodel.dart';
import 'screens/lease_signature_screen.dart';
import 'services/lease_signature_service.dart';
import 'viewmodels/lease_signature_viewmodel.dart';

Widget? leaseSignaturePage(String? name, Object? arguments) => switch (name) {
  RouteName.leaseSignature => MultiProvider(
    providers: [
      Provider<LeaseSignatureService>(
        create: (context) => LeaseSignatureService(context.read<ApiClient>()),
      ),
      ChangeNotifierProxyProvider<SessionViewModel, LeaseSignatureViewModel>(
        create: (context) => LeaseSignatureViewModel(
          context.read<LeaseSignatureService>(),
          signatureId: arguments is ResourceArgs && arguments.isValid
              ? arguments.id
              : null,
        ),
        update: (_, session, viewModel) => viewModel!..bind(session.user?.id),
      ),
    ],
    child: const LeaseSignatureScreen(),
  ),
  _ => null,
};
