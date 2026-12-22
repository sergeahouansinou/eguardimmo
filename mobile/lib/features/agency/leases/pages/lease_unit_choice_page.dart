import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/api_client.dart';
import '../../properties/services/properties_service.dart';
import '../../properties/services/units_service.dart';
import '../../shared/agency_scope.dart';
import '../screens/lease_unit_choice_screen.dart';
import '../services/unit_choice_service.dart';
import '../viewmodels/unit_choice_viewmodel.dart';

Widget leaseUnitChoicePage(Object? arguments) => agencyScope(
  providers: (context, organization) => [
    Provider(
      create: (c) => UnitChoiceService(
        PropertiesService(c.read<ApiClient>()),
        UnitsService(c.read<ApiClient>()),
      ),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          UnitChoiceViewModel(c.read<UnitChoiceService>(), organization)
            ..load(),
    ),
  ],
  child: const LeaseUnitChoiceScreen(),
);
