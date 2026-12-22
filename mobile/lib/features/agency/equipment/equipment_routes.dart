import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../services/agency_access_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/agency_gate.dart';
import 'equipment_route_names.dart';
import 'screens/equipment_screen.dart';
import 'services/equipment_service.dart';
import 'viewmodels/equipment_detail_viewmodel.dart';

Widget? equipmentPage(String? name, Object? arguments) => switch (name) {
  EquipmentRoutes.detail => resourcePage(arguments, _detail),
  _ => null,
};

Widget _detail(String id) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: [
        Provider<EquipmentService>(
          create: (c) => EquipmentService(c.read<ApiClient>()),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
                ..load(),
        ),
        ChangeNotifierProvider(
          key: ValueKey(id),
          create: (c) => EquipmentDetailViewModel(
            c.read<EquipmentService>(),
            organization,
            id,
          )..load(),
        ),
      ],
      child: const EquipmentScreen(),
    ),
  ),
);
